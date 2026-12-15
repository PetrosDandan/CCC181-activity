# CampusQueue persistence test

## Restart test

Five tickets were created across Breakfast pickup, Lunch pickup, and Coffee and snacks. The final states included one called, one served, one left, and two waiting tickets.

Before stopping Docker, PostgreSQL returned:

```text
2|called|1|2026-12-15 17:50:27.515702+00
3|left|2|2026-12-15 17:51:17.362537+00
5|served|1|2026-12-15 17:52:42.911494+00
6|waiting|2|2026-12-15 17:52:42.937166+00
7|waiting|2|2026-12-15 17:52:42.948949+00
```

I stopped Flask, ran `docker compose down`, restarted with `docker compose up -d`, waited until PostgreSQL reported healthy, then queried the same columns. The returned five rows had exactly the same ticket IDs, statuses, service IDs and timestamps. NFR-01 passed. The PostgreSQL named volume `pgdata` preserves data when the container is recreated.

![Staff dashboard before restart](screenshots/before-restart.png)

![Staff dashboard after restart](screenshots/after-restart.png)

The images show the dashboard before and after. The SQL rows above are transcribed from the actual psql query; add a terminal screenshot of that query output if your instructor requires the terminal in the same frame.

## Rebuild from scratch

After preserving the restart-test evidence, I ran:

```powershell
docker compose down -v
docker compose up -d
flask --app app db upgrade
flask --app app seed
```

The empty volume was recreated, both migrations applied in order, and seeding returned the three active cafeteria services. The join page loaded and a test ticket could be created. NFR-01's rebuild check passed.

`down -v` removes the database volume and all its data; do not use it for routine stops.
