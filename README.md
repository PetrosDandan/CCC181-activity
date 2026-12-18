# QueueBites

QueueBites is a student-built cafeteria queue app for the CCC181 campus setting. Students join breakfast, lunch, or coffee-and-snacks queues, follow their ticket, and leave while waiting. Staff can filter queues, call the next ticket, mark called tickets served or no-show, and review reports. Priority tickets are served first.

The app's [requirements](docs/requirements.md), Week 4 [schema](docs/week4/schema.md), and versioned [REST API](docs/api.md) describe what the app stores and exposes. Staff routes are intentionally open for this course milestone; staff authentication is deferred to Week 11.

## Run locally

Prerequisites: Python 3.11+ and Docker Desktop/Engine with Compose.

1. Copy `.env.example` to `.env`. Replace the placeholder password with a local password and use the same password in `POSTGRES_PASSWORD` and `DATABASE_URL`. Set `SECRET_KEY` to a long random local value. Never commit `.env`.
2. Start PostgreSQL and install the Python packages:

   ```powershell
   docker compose up -d
   py -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   ```
3. Apply migrations, seed cafeteria services, and run Flask:

   ```powershell
   flask --app app db upgrade
   flask --app app seed
   flask --app app run --debug
   ```

Open `http://127.0.0.1:5000`. API routes are under `/api/v1`; see [docs/api.md](docs/api.md).

## Flutter app

The mobile client is in [`mobile/queuebites`](mobile/queuebites); see the [mobile setup guide](docs/mobile.md) for emulator, iOS simulator, and physical-device API addresses.

## Run tests

Tests require a separate, disposable PostgreSQL database. Do not point `TEST_DATABASE_URL` at your normal development or production database.

```powershell
docker compose exec -T db createdb -U campusqueue codebase_queue_test
$env:TEST_DATABASE_URL = "postgresql+psycopg://campusqueue:<your-local-password>@localhost:5433/codebase_queue_test"
$env:DATABASE_URL = $env:TEST_DATABASE_URL
flask --app app db upgrade
python -m unittest discover -s tests -v
Remove-Item Env:TEST_DATABASE_URL, Env:DATABASE_URL
```

Stop the database with `docker compose down`; the named volume preserves its data. **Do not use `docker compose down -v`** unless you intend to delete the database volume.
