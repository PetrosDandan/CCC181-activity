"""Versioned JSON API for QueueBites."""

from flask import Blueprint, current_app, jsonify, request, url_for
from sqlalchemy import func
from sqlalchemy.exc import IntegrityError
from werkzeug.exceptions import HTTPException

from models import Service, Ticket, User, db
from queries import call_next, queue_position, queue_positions

api = Blueprint("api", __name__, url_prefix="/api/v1")
STATUSES = {"waiting", "called", "served", "no-show", "left"}
NEXT_STATUS = {
    "waiting": {"called", "left"},
    "called": {"served", "no-show", "waiting"},
}
PICKUP_OPTIONS = {"Takeaway", "Eat here"}


def problem(status, title, errors=None):
    body = {"title": title, "status": status}
    if errors:
        body["errors"] = errors
    return jsonify(body), status


@api.errorhandler(HTTPException)
def handle_http_error(error):
    return problem(error.code or 500, error.name)


@api.app_errorhandler(HTTPException)
def handle_api_routing_error(error):
    if request.path.startswith(f"{api.url_prefix}/"):
        return problem(error.code or 500, error.name)
    return error


@api.errorhandler(Exception)
def handle_api_error(error):
    db.session.rollback()
    current_app.logger.exception("Unhandled API error")
    return problem(500, "Something went wrong.")


def service_json(service):
    return {
        "id": service.id,
        "name": service.name,
        "avg_minutes": service.avg_minutes,
        "active": service.active,
    }


def ticket_json(ticket, queue_place=None):
    position, in_line = (
        queue_position(ticket.id) if queue_place is None else queue_place
    )
    return {
        "id": ticket.id,
        "status": ticket.status,
        "service_id": ticket.service_id,
        "service": ticket.service.name,
        "priority": ticket.priority,
        "pickup": ticket.pickup,
        "position": position,
        "in_line": in_line,
        "created_at": ticket.created_at.isoformat(),
        "called_at": ticket.called_at.isoformat() if ticket.called_at else None,
    }


def _json_object():
    data = request.get_json(silent=True)
    return data if isinstance(data, dict) else None


def _valid_service_values(data, *, partial=False):
    errors = {}
    name = data.get("name")
    if not partial or "name" in data:
        if not isinstance(name, str) or not name.strip() or len(name.strip()) > 60:
            errors["name"] = "Required, up to 60 characters."

    minutes = data.get("avg_minutes")
    if not partial or "avg_minutes" in data:
        if not isinstance(minutes, int) or isinstance(minutes, bool) or minutes <= 0:
            errors["avg_minutes"] = "Required positive integer."

    if partial and "active" in data and not isinstance(data["active"], bool):
        errors["active"] = "Must be a boolean."
    if partial and not any(key in data for key in ("name", "avg_minutes", "active")):
        errors["body"] = "Provide name, avg_minutes, or active."
    return errors


def _valid_ticket_values(data):
    errors = {}
    name = data.get("name")
    if not isinstance(name, str) or not name.strip() or len(name.strip()) > 80:
        errors["name"] = "Required, up to 80 characters."

    email = data.get("email")
    if (
        not isinstance(email, str)
        or "@" not in email
        or "." not in email
        or len(email.strip()) > 120
    ):
        errors["email"] = "Enter a valid email address (up to 120 characters)."

    service_id = data.get("service_id")
    if not isinstance(service_id, int) or isinstance(service_id, bool):
        errors["service_id"] = "Required integer."
    else:
        service = db.session.get(Service, service_id)
        if service is None or not service.active:
            errors["service_id"] = "Choose an active service."

    pickup = data.get("pickup", "Takeaway")
    if not isinstance(pickup, str) or pickup not in PICKUP_OPTIONS:
        errors["pickup"] = "Choose Takeaway or Eat here."

    dietary_note = data.get("dietary_note", "")
    if not isinstance(dietary_note, str) or len(dietary_note.strip()) > 120:
        errors["dietary_note"] = "Must be text up to 120 characters."

    priority = data.get("priority", False)
    if not isinstance(priority, bool):
        errors["priority"] = "Must be a boolean."
    return errors


@api.get("/services")
def list_services():
    stmt = db.select(Service).filter_by(active=True).order_by(Service.name)
    return [service_json(service) for service in db.session.scalars(stmt)]


@api.get("/services/<int:service_id>")
def get_service(service_id):
    return service_json(db.get_or_404(Service, service_id))


@api.post("/services")
def create_service():
    data = _json_object()
    if data is None:
        return problem(400, "Body must be a JSON object.")
    errors = _valid_service_values(data)
    if errors:
        return problem(422, "Invalid service.", errors)

    service = Service(
        name=data["name"].strip(),
        avg_minutes=data["avg_minutes"],
    )
    db.session.add(service)
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return problem(409, "A service with that name already exists.")
    return (
        service_json(service),
        201,
        {"Location": url_for("api.get_service", service_id=service.id)},
    )


@api.patch("/services/<int:service_id>")
def update_service(service_id):
    service = db.get_or_404(Service, service_id)
    data = _json_object()
    if data is None:
        return problem(400, "Body must be a JSON object.")
    errors = _valid_service_values(data, partial=True)
    if errors:
        return problem(422, "Invalid service.", errors)

    if "name" in data:
        service.name = data["name"].strip()
    if "avg_minutes" in data:
        service.avg_minutes = data["avg_minutes"]
    if "active" in data:
        service.active = data["active"]
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return problem(409, "A service with that name already exists.")
    return service_json(service)


@api.delete("/services/<int:service_id>")
def delete_service(service_id):
    service = db.get_or_404(Service, service_id)
    if service.tickets:
        return problem(409, "A service with ticket history cannot be deleted.")
    db.session.delete(service)
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return problem(409, "A service with ticket history cannot be deleted.")
    return "", 204


@api.get("/tickets")
def list_tickets():
    status = request.args.get("status", "waiting")
    if status not in STATUSES:
        return problem(400, f"Unknown status '{status}'.")

    try:
        limit = int(request.args.get("limit", 20))
        offset = int(request.args.get("offset", 0))
    except ValueError:
        return problem(400, "limit and offset must be integers.")
    limit = min(max(limit, 1), 100)
    offset = max(offset, 0)

    stmt = db.select(Ticket).filter_by(status=status)
    raw_service_id = request.args.get("service_id")
    if raw_service_id is not None:
        try:
            service_id = int(raw_service_id)
        except ValueError:
            return problem(400, "service_id must be an integer.")
        stmt = stmt.filter_by(service_id=service_id)

    total = db.session.scalar(
        db.select(func.count()).select_from(stmt.subquery())
    )
    tickets = db.session.scalars(
        stmt.order_by(Ticket.priority.desc(), Ticket.created_at, Ticket.id)
        .limit(limit)
        .offset(offset)
    ).all()
    positions = queue_positions([ticket.id for ticket in tickets])
    return {
        "items": [
            ticket_json(ticket, positions.get(ticket.id, (None, None)))
            for ticket in tickets
        ],
        "total": total,
        "limit": limit,
        "offset": offset,
    }


@api.get("/tickets/<int:ticket_id>")
def get_ticket(ticket_id):
    return ticket_json(db.get_or_404(Ticket, ticket_id))


@api.post("/tickets")
def create_ticket():
    data = _json_object()
    if data is None:
        return problem(400, "Body must be a JSON object.")
    errors = _valid_ticket_values(data)
    if errors:
        return problem(422, "Invalid ticket.", errors)

    email = data["email"].strip().lower()
    user = db.session.scalar(db.select(User).filter_by(email=email))
    if user is None:
        user = User(name=data["name"].strip(), email=email)
    else:
        user.name = data["name"].strip()

    ticket = Ticket(
        user=user,
        service_id=data["service_id"],
        pickup=data.get("pickup", "Takeaway"),
        dietary_note=data.get("dietary_note", "").strip(),
        priority=data.get("priority", False),
    )
    db.session.add(ticket)
    try:
        db.session.commit()
    except IntegrityError:
        db.session.rollback()
        return problem(409, "Ticket conflicts with existing data.")
    return (
        ticket_json(ticket),
        201,
        {"Location": url_for("api.get_ticket", ticket_id=ticket.id)},
    )


@api.patch("/tickets/<int:ticket_id>")
def update_ticket(ticket_id):
    ticket = db.get_or_404(Ticket, ticket_id)
    data = _json_object()
    if data is None or "status" not in data:
        return problem(422, "Invalid change.", {"status": "Required."})

    new_status = data["status"]
    if not isinstance(new_status, str) or new_status not in STATUSES:
        return problem(
            422,
            "Invalid change.",
            {"status": f"Must be one of {sorted(STATUSES)}."},
        )
    if new_status not in NEXT_STATUS.get(ticket.status, set()):
        return problem(409, f"Cannot go from {ticket.status} to {new_status}.")

    ticket.status = new_status
    if new_status == "called":
        ticket.called_at = func.now()
    elif new_status == "waiting":
        ticket.called_at = None
    db.session.commit()
    return ticket_json(ticket)


@api.delete("/tickets/<int:ticket_id>")
def delete_ticket(ticket_id):
    db.session.delete(db.get_or_404(Ticket, ticket_id))
    db.session.commit()
    return "", 204


@api.post("/services/<int:service_id>/call-next")
def api_call_next(service_id):
    service = db.get_or_404(Service, service_id)
    if not service.active:
        return problem(409, "This service is inactive.")
    ticket = call_next(service_id)
    if ticket is None:
        return problem(409, "No one is waiting for this service.")
    return ticket_json(ticket)
