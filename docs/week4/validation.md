# CampusQueue validation evidence

## Browser and Flask checks

The join form includes `required` for name, email, service and pickup, uses `type="email"`, and limits names/emails/dietary notes to their database column lengths. These checks guide normal browser users; Flask repeats the checks for requests that skip the browser.

| Rule | Layer | How I tested it | Result |
| --- | --- | --- | --- |
| Name, email, service and pickup are required/valid | Flask | `curl.exe` POST with an empty name, invalid email, service ID `999`, and invalid pickup | HTTP 400; ticket count unchanged |
| Email must be valid | Flask | `curl.exe` POST with `email=not-an-email` | HTTP 400; ticket count unchanged |
| Name cannot exceed 80 characters | Flask | `curl.exe` POST with an 81-character name | HTTP 400; ticket count unchanged |
| Service must exist and be active | Flask | `curl.exe` POST with service ID `999999`; app test client also tried a deactivated service | HTTP 400; ticket count unchanged |
| Ticket IDs are unique under simultaneous joins | Database | Five concurrent Flask test-client requests to `/join` | Five distinct PostgreSQL-generated ticket IDs |

## Database constraint checks

Each statement was sent directly to PostgreSQL to bypass Flask. PostgreSQL rejected every invalid operation:

| Rule | Layer | Direct test | PostgreSQL error |
| --- | --- | --- | --- |
| FOREIGN KEY | Database | Insert ticket with `user_id=999999` | `insert or update on table "tickets" violates foreign key constraint "tickets_user_id_fkey"` |
| CHECK (status) | Database | Insert ticket with status `lost` | `new row for relation "tickets" violates check constraint "ck_tickets_status_valid"` |
| UNIQUE | Database | Insert a second user with an existing email | `duplicate key value violates unique constraint "users_email_key"` |
| CHECK (average minutes) | Database | Insert service with `avg_minutes=0` | `new row for relation "services" violates check constraint "ck_services_avg_minutes_positive"` |
| NOT NULL | Database | Insert user with `name=NULL` | `null value in column "name" of relation "users" violates not-null constraint` |
| ON DELETE RESTRICT | Database | Delete service referenced by tickets | `update or delete on table "services" violates foreign key constraint "tickets_service_id_fkey" on table "tickets"` |

The Python source check `git grep -nE "f[\"'].*(SELECT|INSERT|UPDATE|DELETE)" -- "*.py"` returned no matches. Database operations use SQLAlchemy's query builder and bound parameters rather than SQL assembled from user input.
