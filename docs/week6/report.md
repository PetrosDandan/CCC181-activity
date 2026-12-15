# QueueBites — Week 6 report

## Title details

- **App:** QueueBites
- **Setting:** Campus cafeteria
- **Full name:** Dan Allen T. Petros
- **Student ID:** 2022-2498
- **Section:** CS3A
- **Initial presentation:** December 2, 2026
- **Final demonstration:** December 16, 2026
- **Pull request:** [#3](https://github.com/PetrosDandan/CCC181-activity/pull/3)

QueueBites is a student-built cafeteria queue prototype for CCC181.

## Requirements and query design

The Week 6 questions and REST contract were planned in [plan.md](plan.md). The design keeps the existing priority lane: each service is ordered by priority, then creation timestamp, then ticket ID. The staff dashboard's three-table join returns a ready-to-display row set. The student ticket uses `ROW_NUMBER()` and `COUNT()` partitioned by service for a live position. Reports use a daily CTE with conditional aggregates, a service `LEFT JOIN`, and grouped service/day counts for people who left before service.

The call-next operation locks one waiting row with `FOR UPDATE SKIP LOCKED`, updates it to called, and commits the same transaction. The database prevents a simultaneous call from assigning the same row twice; the priority ordering chooses the next eligible row.

## API

The versioned API is documented in [docs/api.md](../api.md). It covers active service listing and service CRUD, paginated/filterable ticket listing, ticket CRUD and status changes, and call-next. API failures share a JSON error envelope and use appropriate HTTP status codes. Customer name and email are not returned in ticket JSON.

The Postman requests are in [postman_collection.json](postman_collection.json). The automated API tests are in [tests/test_api.py](../../tests/test_api.py) and require a separate PostgreSQL test database. Record the Postman run and the live demonstration evidence before submission.

## Index and performance evidence

The migration adds a partial queue-order index, a creation-time reporting index, and a user foreign-key index. I benchmarked the queue lookup on 200,000 synthetic rows in a transaction on the isolated PostgreSQL test database; the transaction rolled back the temporary table afterward.

**Measured before:** Sequential scan over 200,000 rows, then top-N sort; execution time **10.695 ms**.

**Measured after:** `Index Only Scan` using the partial queue index; execution time **0.025 ms**. The query plan confirms the intended access path. Timings are one local run and will vary with hardware and cache state.

```text
Before: Seq Scan on benchmark_tickets
        Rows Removed by Filter: 198000
        Sort Method: top-N heapsort
        Execution Time: 10.695 ms

After:  Index Only Scan using benchmark_tickets_waiting_idx
        Index Cond: (service_id = 42)
        Heap Fetches: 1
        Execution Time: 0.025 ms
```

## Validation and tests

Validation checks required fields, types, active service selection, pickup values, priority booleans, status transitions, and request filters. PostgreSQL retains the foreign-key, unique, and check constraints. Run the isolated integration suite:

```powershell
python -m unittest discover -s tests -v
```

**Test result:** All six API and screen integration tests passed against an isolated PostgreSQL database; the suite includes simultaneous call-next requests and verifies distinct ticket IDs.

## Demonstration plan

The presentation sequence is recorded in [demo-plan.md](demo-plan.md). The initial demo covers the web app, API, reports, and query plan; the final demo adds the Flutter client. The app has no authentication yet, so it is not suitable for real customer data or public deployment.

## Declaration

An AI assistant using Copilot SDK in VS Code helped implement the queries, API, redesign, tests, and draft this report. The Week 5/6 course lectures and hands-on activity were used as the assignment requirements. Replace pending evidence with actual output and add any additional sources or tools used before submitting.
