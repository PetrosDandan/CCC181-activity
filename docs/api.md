# QueueBites REST API

The JSON API is versioned under `/api/v1`. Start the app locally, then use `http://127.0.0.1:5000/api/v1` as the base URL. Import [the Postman collection](week6/postman_collection.json) for example requests.

Staff and API routes are intentionally unauthenticated for this class prototype. Do not expose it to the public internet with real customer data. Ticket responses omit the customer's email and name.

## Response conventions

- JSON request bodies must be objects and use `Content-Type: application/json`.
- Successful creation returns `201 Created` with a `Location` header.
- Successful reads and updates return `200 OK`.
- Successful deletes return `204 No Content`.
- Invalid JSON shape/query parameters return `400 Bad Request`.
- Invalid field values return `422 Unprocessable Entity`.
- Missing records return `404 Not Found`.
- Duplicate/conflicting operations and invalid status transitions return `409 Conflict`.
- Every API error is JSON with `title` and `status`; field errors may add `errors`:

  ```json
  {
    "title": "Invalid ticket.",
    "status": 422,
    "errors": {
      "email": "Enter a valid email address (up to 120 characters)."
    }
  }
  ```

## Services

| Method and path | Success | Notes |
| --- | --- | --- |
| `GET /services` | `200` | Returns active services. |
| `GET /services/{service_id}` | `200` | Returns one service, including its active state. |
| `POST /services` | `201` | Requires `name` (1–60 characters) and positive integer `avg_minutes`. |
| `PATCH /services/{service_id}` | `200` | Accepts one or more of `name`, `avg_minutes`, and boolean `active`. |
| `DELETE /services/{service_id}` | `204` | Returns `409` if ticket history exists. |

Example create body:

```json
{"name": "Lunch pickup", "avg_minutes": 15}
```

## Tickets

| Method and path | Success | Notes |
| --- | --- | --- |
| `GET /tickets?status=waiting&service_id=1&limit=20&offset=0` | `200` | Status defaults to `waiting`; limit is 1–100 and capped at 100. Response has `items`, `total`, `limit`, and `offset`. |
| `GET /tickets/{ticket_id}` | `200` | Includes live `position` and `in_line` for waiting tickets. |
| `POST /tickets` | `201` | Requires `name`, `email`, and active `service_id`; `pickup`, `dietary_note`, and `priority` are optional. |
| `PATCH /tickets/{ticket_id}` | `200` | Body is `{"status":"..."}` and transition must be allowed. |
| `DELETE /tickets/{ticket_id}` | `204` | Permanently deletes the ticket. |
| `POST /services/{service_id}/call-next` | `200` | Atomically calls the next ticket; returns `409` if the service is inactive or its queue is empty. |

Ticket creation example:

```json
{
  "name": "Queue Guest",
  "email": "guest@example.test",
  "service_id": 1,
  "pickup": "Takeaway",
  "dietary_note": "",
  "priority": false
}
```

The queue uses the app's priority lane: priority tickets are ordered before regular tickets, then by `created_at` and unique ticket ID. `position` is calculated from waiting tickets only and is never persisted as a column. Valid statuses are `waiting`, `called`, `served`, `no-show`, and `left`; allowed transitions are `waiting → called|left`, `called → served|no-show|waiting`.

## Status/error quick reference

| Situation | Status |
| --- | --- |
| Created a ticket or service | `201` |
| Read/list/update/call-next success | `200` |
| Deleted successfully | `204` |
| Malformed body, filter, or pagination | `400` |
| Invalid field value | `422` |
| Missing service/ticket | `404` |
| Duplicate service, invalid transition, inactive or empty call-next, protected service delete | `409` |
