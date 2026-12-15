"""Database queries for queue displays, reports, and atomic queue actions."""

from sqlalchemy import func, text

from models import Ticket, db

WAITING_LIST = text("""
    SELECT t.id,
           t.service_id,
           u.name AS person,
           s.name AS service,
           t.status,
           t.priority,
           t.created_at,
           t.created_at < now() - (
               SELECT AVG(called_at - created_at)
               FROM tickets
               WHERE called_at IS NOT NULL
           ) AS waiting_long
    FROM tickets t
    JOIN users u ON u.id = t.user_id
    JOIN services s ON s.id = t.service_id
    WHERE t.status IN ('waiting', 'called')
      AND (CAST(:service_id AS integer) IS NULL OR t.service_id = :service_id)
    ORDER BY t.priority DESC, t.created_at, t.id
""")

POSITION = text("""
    WITH line AS (
        SELECT id,
               ROW_NUMBER() OVER (
                   PARTITION BY service_id
                   ORDER BY priority DESC, created_at, id
               ) AS position,
               COUNT(*) OVER (PARTITION BY service_id) AS in_line
        FROM tickets
        WHERE status = 'waiting'
    )
    SELECT position, in_line
    FROM line
    WHERE id = :ticket_id
""")

DAILY_SUMMARY = text("""
    WITH daily AS (
        SELECT (created_at AT TIME ZONE 'Asia/Manila')::date AS day,
               COUNT(*) AS joined,
               COUNT(*) FILTER (WHERE status = 'served') AS served,
               COUNT(*) FILTER (WHERE status = 'no-show') AS no_show,
               COUNT(*) FILTER (WHERE status = 'left') AS left_queue
        FROM tickets
        GROUP BY 1
    )
    SELECT day, joined, served, no_show, left_queue,
           ROUND(100.0 * served / NULLIF(joined, 0), 1) AS served_pct
    FROM daily
    ORDER BY day DESC
    LIMIT 7
""")

SERVICES_TODAY = text("""
    SELECT s.id,
           s.name,
           COUNT(t.id) AS tickets,
           COUNT(t.id) FILTER (WHERE t.status = 'left') AS left_queue,
           AVG(t.called_at - t.created_at) AS avg_wait
    FROM services s
    LEFT JOIN tickets t
           ON t.service_id = s.id
          AND (t.created_at AT TIME ZONE 'Asia/Manila')::date
              = (now() AT TIME ZONE 'Asia/Manila')::date
    GROUP BY s.id, s.name
    ORDER BY tickets DESC, s.name
""")

LEFT_BY_SERVICE_DAY = text("""
    SELECT (t.created_at AT TIME ZONE 'Asia/Manila')::date AS day,
           s.name AS service,
           COUNT(*) AS left_queue
    FROM tickets t
    JOIN services s ON s.id = t.service_id
    WHERE t.status = 'left'
    GROUP BY 1, s.id, s.name
    ORDER BY day DESC, s.name
    LIMIT 21
""")


def waiting_list(service_id=None):
    return db.session.execute(
        WAITING_LIST,
        {"service_id": service_id},
    ).mappings().all()


def queue_position(ticket_id):
    row = db.session.execute(POSITION, {"ticket_id": ticket_id}).first()
    return (row.position, row.in_line) if row else (None, None)


def queue_positions(ticket_ids):
    if not ticket_ids:
        return {}
    line = (
        db.select(
            Ticket.id.label("id"),
            func.row_number()
            .over(
                partition_by=Ticket.service_id,
                order_by=(Ticket.priority.desc(), Ticket.created_at, Ticket.id),
            )
            .label("position"),
            func.count()
            .over(partition_by=Ticket.service_id)
            .label("in_line"),
        )
        .where(Ticket.status == "waiting")
        .cte("line")
    )
    rows = db.session.execute(
        db.select(line.c.id, line.c.position, line.c.in_line).where(
            line.c.id.in_(ticket_ids)
        )
    )
    return {row.id: (row.position, row.in_line) for row in rows}


def daily_summary():
    return db.session.execute(DAILY_SUMMARY).mappings().all()


def services_today():
    return db.session.execute(SERVICES_TODAY).mappings().all()


def left_by_service_day():
    return db.session.execute(LEFT_BY_SERVICE_DAY).mappings().all()


def call_next(service_id):
    stmt = (
        db.select(Ticket)
        .filter_by(service_id=service_id, status="waiting")
        .order_by(Ticket.priority.desc(), Ticket.created_at, Ticket.id)
        .limit(1)
        .with_for_update(skip_locked=True)
    )
    ticket = db.session.scalars(stmt).first()
    if ticket is None:
        db.session.rollback()
        return None

    ticket.status = "called"
    ticket.called_at = db.func.now()
    db.session.commit()
    return ticket
