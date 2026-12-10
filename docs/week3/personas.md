# Campus cafeteria personas

The interview evidence below is a research-ready draft based on the cafeteria setting selected for this prototype. Replace bracketed claims with your actual Week 1 interview/observation records before academic submission.

## Mika Santos, the person waiting

> "I want to know when it is my turn so I can stop standing by the counter."

|  |  |
| --- | --- |
| **Photo or sketch** | A neutral student icon; no real person's photo |
| **Age, role and background** | 19, second-year student, moves between classes and cafeteria services (prototype context) |
| **Goals** | Join a lunch line quickly, know her position, leave only when truly necessary |
| **Frustrations** | Unclear line order and having to stand near the counter to know whether an order is ready (prototype context) |
| **Devices and context** | Smartphone while walking or eating with friends |
| **Tech comfort** | High, but slow campus mobile data is possible |
| **Accessibility needs** | Large status text, readable contrast, and clear text labels |

### Scenario

Mika arrives at lunch, chooses "Lunch pickup," joins from her phone, and watches the position update while deciding whether to find a seat. When staff call her number, she needs to recognize it immediately and go to the counter.

### Top tasks in the app

| Task | Screen | Requirement ID |
| --- | --- | --- |
| Join for lunch pickup | Join | FR-01 |
| Check ticket number, position and status | My place | FR-02 |
| Leave the queue if plans change | My place | FR-05 |

### What this means for my interface

1. Because Mika checks her phone while moving, her ticket number and position must be the largest information on My place.
2. Because campus data can be slow, pages must remain lightweight and avoid large images.
3. Because Mika may be called while away from the counter, status must update automatically.

## Alex Rivera, the staff member

> "The fastest way to help is to know who is next and avoid calling the same person twice."

|  |  |
| --- | --- |
| **Photo or sketch** | A neutral counter-staff icon; no real person's photo |
| **Age, role and background** | Cafeteria counter worker, manages several services during busy periods (prototype context) |
| **Goals** | Call the next ticket, mark orders served, and handle no-shows |
| **Frustrations** | Crowded counters, repeated queue questions, and difficulty seeing the next person (prototype context) |
| **Devices and context** | Shared desktop or phone at a busy pickup counter |
| **Tech comfort** | Medium; needs obvious controls and short labels |
| **Accessibility needs** | Large targets, distinct text labels, readable table headers, and limited scrolling |

### Scenario

Alex opens the staff dashboard during lunch, filters to Lunch pickup, and sees waiting tickets in order. One tap calls the next person, and later one tap marks the ticket served or no-show.

### Top tasks in the app

| Task | Screen | Requirement ID |
| --- | --- | --- |
| Filter waiting tickets by cafeteria service | Staff | FR-03 |
| Call the next person in line | Staff | FR-04 |
| Mark a ticket served or no-show | Staff | FR-06 |

### What this means for my interface

1. Because Alex is busy at the counter, the Call next button must be the most prominent action.
2. Because Alex uses a shared screen, the service filter and table must be easy to understand.
3. Because the queue is long, priority tickets and waiting counts must be visible before Alex acts.
