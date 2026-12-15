# Week 6 plan — advanced queries and API

## Questions the app must answer

1. **Who is waiting or already called for each service?** Show the student's display name, service, status, lane, join time, and whether a waiting ticket has exceeded the average historical wait.
2. **What is my current place in line?** Rank only waiting tickets within the same service, ordered by priority first, then join time, then unique ticket ID. Called tickets are no longer waiting.
3. **How did the queue perform?** Summarize daily joined/served/no-show/left totals and service wait times; count tickets that left before service by service and day.
4. **Who is next?** Call the highest-priority, oldest waiting ticket for one service without allowing simultaneous staff actions to call the same row.
5. **Can another program use the queue?** Offer documented JSON resources for services and tickets, including the same position rule and a call-next action.

The app already promises a priority lane. The lecture's FIFO-only example is adapted consistently: all queue ranks and call-next ordering use `priority DESC, created_at, id`. A window function computes position at read time, so it is never stored stale.

## Query design

| Page/action | Query design |
| --- | --- |
| Staff dashboard | Parameterized three-table SQL join of tickets, users, and services; ordered by priority and join time. A scalar subquery compares a waiting ticket's age with the average historical called-to-created interval. |
| Student ticket | `ROW_NUMBER()` and `COUNT()` window functions partitioned by service, counting only waiting tickets. |
| Reports | A daily CTE with conditional aggregates, a service `LEFT JOIN` that keeps services with zero tickets, and grouped service/day counts for tickets that left. |
| Call next | Transactional ORM query using `FOR UPDATE SKIP LOCKED`, then a status update and commit. |
| Index | Partial queue index on service, priority order, creation time, and ticket ID; a creation-time index supports reports and a user foreign-key index supports the join. Compare `EXPLAIN ANALYZE` on a 200,000-row isolated dataset. |

## REST endpoint plan

All endpoints are under `/api/v1`. Errors share a JSON envelope with `title` and `status`; field validation can also include `errors`.

| Method and path | Purpose |
| --- | --- |
| `GET /services` | List active services |
| `GET /services/{service_id}` | Read a service |
| `POST /services` | Create a service |
| `PATCH /services/{service_id}` | Rename, adjust estimate, or activate/deactivate |
| `DELETE /services/{service_id}` | Delete only if no ticket history exists |
| `GET /tickets` | Paginated ticket list; filter by status and service |
| `GET /tickets/{ticket_id}` | Read ticket and its live position |
| `POST /tickets` | Validate input and join the queue |
| `PATCH /tickets/{ticket_id}` | Apply an allowed status transition |
| `DELETE /tickets/{ticket_id}` | Permanently remove a mistaken ticket |
| `POST /services/{service_id}/call-next` | Atomically call the next waiting ticket |

## Validation and demo plan

- Unit/integration tests run against a separate PostgreSQL database using the Flask test client.
- Import [postman_collection.json](postman_collection.json) and set `baseUrl` to `http://127.0.0.1:5000/api/v1`. Run the folder in order; the collection captures service/ticket IDs as it goes.
- Initial presentation: demonstrate a mobile-sized join, a position update, the staff dashboard and call-next, a report, successful and failing API requests, and the database query plan.
- Final demonstration: repeat the web/API flow, explain the priority-aware query and row lock, then connect a Flutter client to the versioned API.

## Limits to explain

There is no authentication in this course prototype. Ticket JSON deliberately omits the customer's email and name. The API is intended for the class demonstration, not production exposure.
