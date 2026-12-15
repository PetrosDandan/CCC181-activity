import os
import re
import sys

from sqlalchemy import create_engine, text


QUERY = """
SELECT id
FROM benchmark_tickets
WHERE service_id = 42 AND status = 'waiting'
ORDER BY priority DESC, created_at, id
LIMIT 1
"""


def explain(connection, label):
    rows = connection.execute(
        text(f"EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT) {QUERY}")
    ).scalars()
    plan = "\n".join(rows)
    match = re.search(r"Execution Time: ([0-9.]+) ms", plan)
    timing = f"{match.group(1)} ms" if match else "not reported"
    print(f"\n{label} — {timing}\n{plan}")
    return plan


def main():
    database_url = os.environ.get("TEST_DATABASE_URL")
    if not database_url:
        sys.exit("Set TEST_DATABASE_URL to an isolated PostgreSQL test database.")

    engine = create_engine(database_url)
    with engine.connect() as connection:
        transaction = connection.begin()
        try:
            connection.execute(text("""
                CREATE TEMP TABLE benchmark_tickets (
                    id BIGINT PRIMARY KEY,
                    service_id INTEGER NOT NULL,
                    status VARCHAR(20) NOT NULL,
                    priority BOOLEAN NOT NULL,
                    created_at TIMESTAMPTZ NOT NULL
                )
            """))
            connection.execute(text("""
                INSERT INTO benchmark_tickets
                SELECT n,
                       (n % 100) + 1,
                       'waiting',
                       n % 10 = 0,
                       now() - n * interval '1 second'
                FROM generate_series(1, 200000) AS rows(n)
            """))
            connection.execute(text("ANALYZE benchmark_tickets"))
            print("Synthetic records: 200000")
            before = explain(connection, "Before the queue index")
            connection.execute(text("""
                CREATE INDEX benchmark_tickets_waiting_idx
                ON benchmark_tickets (
                    service_id,
                    priority DESC,
                    created_at,
                    id
                )
                WHERE status = 'waiting'
            """))
            connection.execute(text("ANALYZE benchmark_tickets"))
            after = explain(connection, "After the queue index")
            if "benchmark_tickets_waiting_idx" not in after:
                sys.exit("The planner did not use the test index; inspect the plan.")
            if "benchmark_tickets_waiting_idx" in before:
                print("The pre-index plan also used an index; compare its index name and timing.")
        finally:
            transaction.rollback()
    engine.dispose()


if __name__ == "__main__":
    main()
