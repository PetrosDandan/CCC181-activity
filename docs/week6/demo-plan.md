# Week 6 demonstration plan

## Initial presentation — web app and API

1. Open QueueBites on a phone-sized viewport and join an active cafeteria service.
2. Show the ticket number, live status, and priority-aware position. Explain that position comes from a PostgreSQL window function.
3. Open the staff dashboard. Show the joined ticket/service/person query, then press **Call next** and show the ticket move from waiting to called.
4. Open Reports. Explain the daily CTE, conditional aggregates, and service/day counts for tickets that left.
5. Run the Postman collection: list services, create and read tickets, call next, try an invalid status transition, and show the common JSON error body.
6. Show the measured `EXPLAIN ANALYZE` output and explain the queue and reporting indexes.

## Final demonstration — web app, API, and Flutter

1. Repeat the join and staff call-next flow.
2. Run the Flutter client from `mobile/queuebites` against `/api/v1`; show cafeteria service selection, ticket creation, persisted ticket recovery after restarting the app, and refreshed status/position after staff calls the ticket.
3. Explain API versioning, field validation, HTTP status codes, the ticket lifecycle, the priority ordering, and `FOR UPDATE SKIP LOCKED`.
4. Point out that authentication is intentionally deferred and the demo API must not be used with real personal data.

## Practice checklist

- [ ] Start PostgreSQL, apply migrations, seed services, and run Flask.
- [ ] Prepare one regular and one priority ticket for the same service.
- [ ] Have Postman configured with `baseUrl` and run the collection once.
- [ ] Keep the report, schema diagram, API docs, and query-plan evidence open.
- [ ] Explain which data is stored, how position is computed, and why the ticket number remains unique.
