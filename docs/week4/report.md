# QueueBites Week 4 report

## Title details

- **App:** QueueBites (formerly CampusQueue)
- **Setting:** Campus cafeteria
- **Full name:** Dan Allen T. Petros
- **Student ID:** 2022-2498
- **Section:** CS3A
- **Date:** 2026-12-16
- **Pull request:** [#2](https://github.com/PetrosDandan/CCC181-activity/pull/2)

## Requirements

I wrote 14 functional requirements and 5 non-functional requirements. The MVP is FR-01 to FR-06, FR-09, FR-11, FR-12 and NFR-01 to NFR-05. The MVP lets students join and follow tickets, lets cafeteria staff work the queue, and preserves ticket data across restarts. The requirements are in [docs/requirements.md](../requirements.md).

The interviewer reports conducting 10 genuine earlier interviews: nine students/customers and one cafeteria staff member. Their feedback supported ticket numbers, visible status/position, a staff waiting list, and quick status changes. One student asked for an approaching-turn notification and another wanted an estimated wait; these became FR-13 and FR-14 for later work. The separate Week 4 check where a participant reviews this requirements list and ranks their top three is still pending; see the honest status in the requirements document.

## ERD

![QueueBites ERD](erd.svg)

One user has many tickets. One service has many tickets. Each ticket belongs to exactly one user and one service. See [docs/week4/schema.md](schema.md).

## Schema

The following is the PostgreSQL 17 `\d` output after applying both migrations:

```text
                                    Table "public.users"
 Column |          Type          | Collation | Nullable |              Default
--------+------------------------+-----------+----------+-----------------------------------
 id     | integer                |           | not null | nextval('users_id_seq'::regclass)
 name   | character varying(80)  |           | not null |
 email  | character varying(120) |           | not null |
Indexes:
    "users_pkey" PRIMARY KEY, btree (id)
    "users_email_key" UNIQUE CONSTRAINT, btree (email)
Referenced by:
    TABLE "tickets" CONSTRAINT "tickets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT

                                      Table "public.services"
   Column    |         Type          | Collation | Nullable |               Default
-------------+-----------------------+-----------+----------+--------------------------------------
 id          | integer               |           | not null | nextval('services_id_seq'::regclass)
 name        | character varying(60) |           | not null |
 avg_minutes | integer               |           | not null |
 active      | boolean               |           | not null | true
Indexes:
    "services_pkey" PRIMARY KEY, btree (id)
    "services_name_key" UNIQUE CONSTRAINT, btree (name)
Check constraints:
    "ck_services_avg_minutes_positive" CHECK (avg_minutes > 0)
Referenced by:
    TABLE "tickets" CONSTRAINT "tickets_service_id_fkey" FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE RESTRICT

                                        Table "public.tickets"
    Column    |           Type           | Collation | Nullable |               Default
--------------+--------------------------+-----------+----------+-------------------------------------
 id           | integer                  |           | not null | nextval('tickets_id_seq'::regclass)
 user_id      | integer                  |           | not null |
 service_id   | integer                  |           | not null |
 status       | character varying(20)    |           | not null | 'waiting'::character varying
 pickup       | character varying(20)    |           | not null | 'Takeaway'::character varying
 dietary_note | character varying(120)   |           | not null | ''::character varying
 priority     | boolean                  |           | not null | false
 created_at   | timestamp with time zone |           | not null | now()
 called_at    | timestamp with time zone |           |          |
Indexes:
    "tickets_pkey" PRIMARY KEY, btree (id)
Check constraints:
    "ck_tickets_pickup_valid" CHECK (pickup::text = ANY (ARRAY['Takeaway'::character varying, 'Eat here'::character varying]::text[]))
    "ck_tickets_status_valid" CHECK (status::text = ANY (ARRAY['waiting'::character varying, 'called'::character varying, 'served'::character varying, 'no-show'::character varying, 'left'::character varying]::text[]))
Foreign-key constraints:
    "tickets_service_id_fkey" FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE RESTRICT
    "tickets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT
```

## Design decisions

1. Priority is stored on `tickets`, not `users`, because a cafeteria visit may use the priority lane independently of another visit (FR-08).
2. Deleting a service with tickets is restricted; staff deactivate it instead, preserving history (FR-06 and FR-07).
3. Position is calculated from waiting tickets and the deterministic order (priority, join time, ticket ID), not stored as a value that would need updating after every queue change (FR-02 and NFR-03).

## Self-review

The schema review kept user identity separate from tickets, added a ticket-ID tie-breaker to queue ordering, and chose service deactivation rather than deleting historical service data. See [schema-review.md](schema-review.md).

## Migrations

- `79c6cebcc272_initial_tables.py` creates users, services, and tickets with their initial keys and constraints.
- `cc20a8d69972_add_services_active.py` adds the non-null `services.active` field with a true default.

## CRUD

Create is `POST /join` (FR-01); read is `GET /queue/<ticket_id>` and `GET /staff` (FR-02/FR-03); update is `POST /staff/tickets/<ticket_id>/<action>` (FR-04); soft delete is `POST /queue/<ticket_id>/leave` (FR-05); hard delete is `POST /staff/tickets/<ticket_id>/delete` (FR-12). Service create/read/update/delete is at `/staff/services` and `/staff/services/<service_id>/...` (FR-06).

**Create — `POST /join` (FR-01):** a student submits their details and receives a ticket.

![Ticket created](screenshots/create-ticket.png)

**Read — `GET /staff` (FR-03):** staff view and filter the active queue.

![Staff queue read](screenshots/read-dashboard.png)

**Update — `POST /staff/tickets/5/serve` (FR-04):** the ticket status changes to served.

![Ticket updated](screenshots/update-ticket.png)

**Soft delete — `POST /queue/3/leave` (FR-05):** the ticket remains stored with status left.

![Ticket soft-deleted](screenshots/soft-delete-ticket.png)

**Hard delete — `POST /staff/tickets/4/delete` (FR-12):** the confirmation is accepted and the ticket is removed.

![Ticket hard-deleted](screenshots/hard-delete-ticket.png)

## Validation

Browser attributes provide early feedback, Flask rejects invalid submissions with HTTP 400, and PostgreSQL rejects invalid direct inserts through `NOT NULL`, `UNIQUE`, `CHECK`, foreign-key, and `ON DELETE RESTRICT` constraints. The most useful error was the service foreign-key restriction, which makes the database protect ticket history even if an application check is bypassed. See [validation.md](validation.md).

## Persistence

The five tickets retained the same IDs, statuses, service IDs and timestamps across `docker compose down` and `docker compose up -d`; NFR-01 passed.

![Dashboard before restarting Docker](screenshots/before-restart.png)

![Dashboard after restarting Docker](screenshots/after-restart.png)

Rebuilding an empty volume with both migrations, seeding, and creating a test ticket also passed. See [persistence.md](persistence.md) for the psql rows and rebuild steps.

## Reflection

The hardest part was making FR-02's position-in-line rule testable when priority tickets and equal timestamps are involved; the implementation orders by priority, join time, then ticket ID. FR-07 will support a report of how many people left before being served, per service and per day.

## Declaration

An AI assistant using Copilot SDK in VS Code helped implement and test the app and draft this report. The Week 4 course activity and its linked lecture notes were used as the assignment requirements. The interview findings are summarized from the actual interviews reported by the interviewer, without participant names; the separate Week 4 requirements-list review remains pending.
