# CampusQueue

CampusQueue is a cafeteria queue app for students and counter staff. Students join breakfast, lunch, or coffee-and-snacks queues, follow their ticket, and leave while waiting. Staff can filter queues, call tickets, mark them served or no-show, and manage services. Priority tickets are served first.

The app's [requirements](docs/requirements.md) and Week 4 [schema](docs/week4/schema.md) describe what the database stores. The staff routes are intentionally open for this course milestone; staff authentication is deferred to Week 11.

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

Open `http://127.0.0.1:5000`. Stop the database with `docker compose down`; the named volume preserves its data. **Do not use `docker compose down -v`** unless you intend to delete the database volume.
