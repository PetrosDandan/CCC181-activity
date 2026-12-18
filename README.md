# QueueBites

QueueBites is a student-built cafeteria queue app for the CCC181 campus setting. Students can join a breakfast, lunch, or coffee-and-snacks queue, track their ticket, and leave while waiting. Cafeteria staff can manage the waiting line, call the next ticket, update ticket outcomes, and review reports.

The web app and Flutter client use the same Flask backend. Flask validates requests and reads or writes queue data in PostgreSQL. PostgreSQL runs in Docker, and a named volume keeps its data when the database container is restarted.

## Requirements

See the [requirements](docs/requirements.md) for the functional and reliability requirements. The database design is in the Week 4 [schema documentation](docs/week4/schema.md).

## API

The JSON API is versioned under `/api/v1`.

- [API documentation](docs/api.md)
- [Postman collection](docs/week6/postman_collection.json)

The API supports service management, ticket creation and lookup, status updates, queue listing, and the staff call-next action. Responses use HTTP status codes and a consistent JSON error format.

## Run it

Prerequisites: Python 3.11 or later and Docker Desktop/Engine with Docker Compose. Flutter and the Android SDK are additionally required to run the mobile client; see [mobile setup](docs/mobile.md).

1. Copy the environment template and set your own local password and secret key. Use the same database password in `POSTGRES_PASSWORD` and `DATABASE_URL`. Never commit `.env`.

   ```powershell
   Copy-Item .env.example .env
   notepad .env
   ```

2. Create and activate a Python virtual environment, then install the backend packages:

   ```powershell
   py -m venv .venv
   .venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

3. Start PostgreSQL:

   ```powershell
   docker compose up -d db
   ```

   Compose maps PostgreSQL's container port `5432` to `localhost:5433` on the development computer.

4. Apply database migrations, add the initial cafeteria services, and start Flask:

   ```powershell
   flask --app app db upgrade
   flask --app app seed
   flask --app app run --debug
   ```

5. Open [http://127.0.0.1:5000](http://127.0.0.1:5000). The API base URL is `http://127.0.0.1:5000/api/v1`.

The default services are:

| Service | Average minutes |
| --- | ---: |
| Breakfast pickup | 10 |
| Lunch pickup | 15 |
| Coffee and snacks | 5 |

The `pgdata` Docker volume preserves the database when you run `docker compose down`. **Do not use `docker compose down -v` unless you intend to delete that volume and its data.**

## Features

### Students

- Join an active service with a name, email, pickup choice, optional dietary note, and priority-lane selection.
- View a ticket number, service, status, join time, and live position in the waiting queue.
- Leave a waiting ticket.
- Use the Flutter app to create and track tickets. The app saves the ticket ID locally and fetches the ticket data from the API when reopened.

### Staff

- View waiting and called tickets and filter the dashboard by service.
- Call the next ticket, with priority tickets first and join time and ticket ID as tie-breakers.
- Mark a called ticket served or no-show, or delete a ticket created by mistake.
- Create, edit, activate/deactivate, and delete cafeteria services. Services with ticket history cannot be deleted.
- Review daily and service-level queue reports.

## Ticket statuses and queue order

The normal ticket lifecycle is:

```text
waiting -> called -> served
                   -> no-show
waiting -> left
```

Only waiting tickets have a queue position. Position is calculated when requested; it is not stored as a fixed value. Within each service, priority tickets are ordered before regular tickets, followed by creation time and ticket ID. The call-next operation locks its selected database row so concurrent staff requests do not call the same waiting ticket.

## Routes

### Web app

| Method | Route | Purpose |
| --- | --- | --- |
| `GET` | `/` | Landing page |
| `GET`, `POST` | `/join` | Display the join form and create a ticket |
| `GET` | `/queue/<ticket_id>` | Display one ticket and its current position |
| `GET` | `/queue/<ticket_id>/status.json` | Return ticket status and position for the web-page refresh |
| `POST` | `/queue/<ticket_id>/leave` | Mark a waiting ticket as left |
| `GET` | `/staff` | Staff dashboard, optionally filtered by service |
| `POST` | `/staff/call-next` | Call the next waiting ticket for a service |
| `POST` | `/staff/tickets/<ticket_id>/<action>` | Mark a called ticket `serve` or `no-show` |
| `POST` | `/staff/tickets/<ticket_id>/delete` | Permanently delete a mistaken ticket |
| `GET`, `POST` | `/staff/services` | List and create services |
| `POST` | `/staff/services/<service_id>/edit` | Update a service |
| `POST` | `/staff/services/<service_id>/delete` | Delete a service with no ticket history |
| `GET` | `/staff/reports` | View queue reports |

### JSON API

| Methods | Routes | Purpose |
| --- | --- | --- |
| `GET`, `POST` | `/api/v1/services` | List or create services |
| `GET`, `PATCH`, `DELETE` | `/api/v1/services/<service_id>` | Read, update, or delete a service |
| `GET`, `POST` | `/api/v1/tickets` | List/filter tickets or create a ticket |
| `GET`, `PATCH`, `DELETE` | `/api/v1/tickets/<ticket_id>` | Read, update status, or delete a ticket |
| `POST` | `/api/v1/services/<service_id>/call-next` | Atomically call the next waiting ticket |

See [docs/api.md](docs/api.md) for request fields, validation, status codes, and response examples.

## Flutter app

The mobile app is in [`mobile/queuebites`](mobile/queuebites). It uses the same API as the web app and does not connect directly to PostgreSQL.

```powershell
cd mobile\queuebites
flutter pub get
flutter run
```

By default, the Android emulator uses `http://10.0.2.2:5000/api/v1` to reach Flask on the development computer. The iOS simulator uses `http://127.0.0.1:5000/api/v1`. For device networking, API URL configuration, and troubleshooting, see the [mobile setup guide](docs/mobile.md).

## Known limits

- Staff pages and the API do not have authentication yet; this is a course prototype, not a production service.
- Priority-lane eligibility is not verified by the app.
- The customer-facing app does not send push notifications or promise an estimated wait time.
- Local development uses HTTP and Flask's development server. Do not expose it publicly or use it with real customer data.

## Tests

Flutter checks run from `mobile\queuebites`:

```powershell
flutter analyze
flutter test
```

Backend integration tests require a separate, disposable PostgreSQL test database. Never point `TEST_DATABASE_URL` at your normal development or production database.

```powershell
docker compose exec -T db createdb -U campusqueue codebase_queue_test
$env:TEST_DATABASE_URL = "postgresql+psycopg://campusqueue:<your-local-password>@localhost:5433/codebase_queue_test"
$env:DATABASE_URL = $env:TEST_DATABASE_URL
flask --app app db upgrade
python -m unittest discover -s tests -v
Remove-Item Env:TEST_DATABASE_URL, Env:DATABASE_URL
```

## Project structure

```text
CCC181/
├── app.py                         Flask web routes and app setup
├── api.py                         Versioned JSON API (/api/v1)
├── models.py                      SQLAlchemy database models
├── queries.py                     Queue, report, and call-next queries
├── compose.yaml                   PostgreSQL Docker service and data volume
├── migrations/                    Versioned database schema changes
├── templates/                     Flask/Jinja web pages
├── static/                        Web CSS and JavaScript
├── docs/
│   ├── api.md                     API reference
│   ├── mobile.md                  Flutter networking and setup guide
│   └── week6/                     Query/API plan, report, and Postman collection
├── mobile/queuebites/
│   ├── lib/                       Flutter screens, models, and API client
│   └── test/                      Flutter unit and widget tests
└── tests/                         Flask/PostgreSQL integration tests
```
