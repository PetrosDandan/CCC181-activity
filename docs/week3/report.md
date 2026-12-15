# QueueBites: Campus Cafeteria Queue

## Title details

- **App:** QueueBites (formerly CampusQueue)
- **Setting:** Campus cafeteria
- **Full name:** TBD
- **Student ID:** TBD
- **Section:** TBD
- **Date:** 2026-12-11
- **Pull request:** TBD

## Personas

Mika Santos is a student who joins by phone and needs a large, current ticket position. Alex Rivera is a counter worker who needs fast service filters and prominent queue actions. See [personas.md](personas.md).

## Screens

Add final phone and laptop screenshots in `screenshots/` and link them here.

- ![Join on a phone](screenshots/join-phone.png) — Mika joins by phone; FR-01.
- ![Join on a laptop](screenshots/join-laptop.png) — Mika joins on a laptop; FR-01.
- ![My place on a phone](screenshots/ticket-phone.png) — Mika checks position and status; FR-02 and FR-05.
- ![My place on a laptop](screenshots/ticket-laptop.png) — Mika checks position and status; FR-02 and FR-05.
- ![Staff on a phone](screenshots/staff-phone.png) — Alex filters and updates the queue; FR-03, FR-04 and FR-06.
- ![Staff on a laptop](screenshots/staff-laptop.png) — Alex handles the queue at the counter; FR-03, FR-04 and FR-06.

## Design decisions

1. The ticket number and status are at the top of My place because Mika may be walking and needs fast recognition.
2. Call next is above the staff table because Alex acts on the same queue repeatedly during a busy period.
3. Priority and per-service waiting counts are visible because a cafeteria counter needs a clear, fair next-action view.

## Self-review

The review found that the join form could be too slow on mobile, that status needed to be visually separate from the queue number, and that the staff table needed named controls and counts. Changes are documented in [feedback.md](feedback.md).

## Accessibility

The app uses one h1 per page, labeled form controls, a skip link, text status labels, 44-pixel controls, responsive layout and a table wrapper. Lighthouse measurements and screenshots must be completed in Chrome.

## Usability test

The test template is in [usability-test.md](usability-test.md). A real representative user and before/after evidence remain to be added before submission.

## Reflection

The hardest parts are producing a complete interface without inventing details as real interview evidence and keeping all staff updates consistent across three screens.

## Declaration

AI tools were used to create the Flask implementation, documentation structure and prototype wireframes. Replace any unconfirmed interview claims with real Week 1 evidence before submission.
