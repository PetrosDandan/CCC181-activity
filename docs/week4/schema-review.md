# CampusQueue schema self-review

## Review entries

### 1. User and ticket separation

**Works well:** A repeat visitor reuses one `users` row while each visit receives a new `tickets` row, supporting FR-01 and repeat visits.

**Problem:** A name or email copied onto every ticket would create inconsistent copies (review question 2).

**Change:** Keep personal identity only in `users`; use `tickets.user_id` and the ORM relationship to display the current name.

### 2. Queue position

**Works well:** `created_at` and `id` provide a stable order without storing a position (review question 3).

**Problem:** Equal timestamps could make two tickets appear in an ambiguous order, and priority visits must be ahead of regular visits (review questions 3 and 4).

**Change:** Compute position by priority, then timestamp, then ticket ID; the primary key gives a deterministic tie-breaker.

### 3. Service history

**Works well:** The ticket-to-service foreign key and `ON DELETE RESTRICT` preserve historical service identity (review question 5).

**Problem:** Deleting a service that already has tickets would break historical references (review question 5).

**Change:** Add `services.active` in a second migration and deactivate services instead; refuse deletion when a service has tickets.

### 4. Visit-specific cafeteria data

**Works well:** Priority, pickup choice, and dietary note are stored per ticket and satisfy FR-08 to FR-10.

**Problem:** A student's lane or pickup choice may differ between visits; storing them on `users` would incorrectly make them permanent (review question 1).

**Change:** Keep these attributes on `tickets` so each visit records its own choices.
