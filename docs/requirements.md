# QueueBites requirements

**Setting:** Campus cafeteria, during breakfast, lunch, and coffee breaks

**People who wait:** Students such as Mika; see [Week 3 personas](week3/personas.md).

**People who serve:** Cafeteria counter staff such as Alex; see [Week 3 personas](week3/personas.md).

**Problem statement:** A student moving between classes needs to join a cafeteria service and follow their ticket without staying at the counter, because they want to use their time while keeping their place in line.

## Functional requirements

| ID | Requirement | Priority | Stores data? | Status |
| --- | --- | --- | --- | --- |
| FR-01 | A student can join an active cafeteria service by entering their name and email. | Must | Yes | Built (Week 4) |
| FR-02 | A student can see their ticket number, service, status, join time, and people ahead. | Must | Yes | Built (Week 6, window query) |
| FR-03 | A staff member can see waiting and called tickets, filter by service, and call the next waiting ticket. | Must | Yes | Built (Week 6, joined query and row locking) |
| FR-04 | A staff member can mark a called ticket as served or no-show. | Must | Yes | Built (Week 4) |
| FR-05 | A student can leave a waiting ticket, which remains in the history. | Must | Yes | Built (Week 4) |
| FR-06 ★ | A staff member can create, rename, deactivate, reactivate, and delete cafeteria services; a service with tickets cannot be deleted. | Must | Yes | Built (Week 4) |
| FR-07 | A staff member can see how many people left before service, per service and day. | Should | Yes | Built (Week 6 reports) |
| FR-08 ★ | A student eligible for the cafeteria priority lane can mark an individual visit as priority, which is served before regular tickets. | Should | Yes | Built (Week 4) |
| FR-09 ★ | A student can select Takeaway or Eat here for each cafeteria ticket. | Must | Yes | Built (Week 4) |
| FR-10 ★ | A student can add an optional dietary note of up to 120 characters to a ticket. | Should | Yes | Built (Week 4) |
| FR-11 | A student can view clear text status and ticket position that refresh automatically. | Must | Yes | Built (Week 4) |
| FR-12 | A staff member can permanently delete a mistakenly created ticket after confirming the action. | Must | Yes | Built (Week 4) |
| FR-13 | A student can receive a notification when their ticket is close to being called. | Should | Yes | Later |
| FR-14 | A student can see an estimated wait time for their service. | Should | No | Later |
| FR-15 | A mobile or web client can list services and create, read, update, and delete tickets using a versioned JSON API. | Must | Yes | Built (Week 6, `/api/v1`) |

## Non-functional requirements

| ID | Requirement | Category | Priority |
| --- | --- | --- | --- |
| NFR-01 | No ticket or ticket status is lost after Flask or PostgreSQL restarts. | Reliability | Must |
| NFR-02 | Every ticket has a unique database-generated number, including when tickets are created concurrently. | Data integrity | Must |
| NFR-03 | Ticket position is computed from stored queue data and is not saved as a stale position value. | Data integrity | Must |
| NFR-04 | Every input is validated in the browser, in Flask, and by database constraints where applicable. | Reliability | Must |
| NFR-05 | No database password, `.env` file, or production secret key is tracked in Git. | Security | Must |
| NFR-06 | Concurrent calls for the same service must not assign one waiting ticket to two staff actions. | Reliability | Must |
| NFR-07 | API errors use one predictable JSON object with an HTTP status that matches the failure. | Interoperability | Must |

## MVP and scope

**MVP:** FR-01 through FR-07, FR-09, FR-11, FR-15, and NFR-01 through NFR-07. Together these requirements let students join and follow a real cafeteria line, let staff work it, expose it to a mobile client, and keep ticket data reliable across restarts.

**Out of scope:** Staff sign-in and authorization are deferred to Week 11; staff routes and the course API are intentionally open. Priority-lane eligibility is not verified by this prototype.

## Requirement check with a person from the setting

The specific Week 4 requirements-list review is **not yet completed**. The interviewer reported 10 genuine earlier interviews (nine students/customers and one cafeteria staff member). Those interviews informed the list, but the participants have not yet reviewed this requirements document or answered the three Week 4 check questions. Keep this distinction clear in the submission.

### Earlier interview findings (reported by the interviewer)

| Participant role(s) | Finding from the actual interview notes | Requirement change |
| --- | --- | --- |
| Student customers | Long lunch lines, unclear order, and limited breaks make a ticket number and a visible position useful. | Kept FR-01/FR-02 as Must. |
| Student customer | Asked for a notification when their turn is close. | Added FR-13 (Should, Later). |
| Student customer | Asked to see an estimated wait. | Added FR-14 (Should, Later). |
| Cafeteria staff | Asked for a waiting list and quick status updates when many people arrive together. | Kept FR-03/FR-04 as Must. |

These are summaries of the interview notes provided by the interviewer; no participant names are included. The interviewees did not rank their top three requirements in the supplied notes.

For the remaining Week 4 requirements review, ask a real cafeteria student or staff member to inspect this list and answer these questions in Cebuano/Bisaya or English:

1. **Naa bay kulang nga kinahanglan nimo?** — Is anything missing that you would need?
2. **Naa bay diri nga sayop o dili importante para nimo?** — Is anything here wrong or not important to you?
3. **Unsa ang tulo ka pinakaimportante para nimo?** — Which three matter most to you?

| Who (role only, no full name) | What they said | What I changed |
| --- | --- | --- |
| Pending Week 4 requirements review | Not yet completed; earlier interviews are summarized above but did not review this requirements list. | Ask the three questions above, record actual feedback/top priorities, and update or justify the requirements. |
