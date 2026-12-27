# 0012 - Back end of the five panels

Status: proposed on 2026-12-27. The build is planned.
[`../architecture/panel-back-end.md`](../architecture/panel-back-end.md) owns the design, the measurements, and the questions for the user.
This record owns only the reasons.

## Context

- The five accepted panels need values that are in many records of many homes.
- The present records have most values, but many of their fields are empty.
- The data scripts of the installed panels are outside version control, and most of their readings replace the reading before.
- The laptop has little free memory.

## Decision 1 - Keep the present records and add events

| Option | Advantages | Disadvantages |
|---|---|---|
| **New fields and events in the present records, selected** | One owner for each fact. Each reader already ignores an unknown event. | A join is necessary at each reading. |
| One database for all records | Fast questions and one form | A second original for each fact, a move of all records, and one more part that can stop |
| Each panel keeps its own history | No change of the present scripts | The panels can disagree, and the agents cannot read the history |

## Decision 2 - Files from a timer, not a server

| Option | Advantages | Disadvantages |
|---|---|---|
| **One script on the present timer writes one file for each tenant, selected** | No permanent memory. After a failure, the last file stays with its age. | A value can be one minute old. |
| Web server with an interface | Immediate values | Permanent memory, a port to protect, and an access rule for each reader |
| Each panel calls the scripts | No file | The same reading runs many times, and agents get a different answer from the panel |

## Decision 3 - Scripts write the facts, not agents

| Option | Advantages | Disadvantages |
|---|---|---|
| **The script of each flow step writes the event, selected** | No tokens, no additional step, and no forgotten record | Work outside the flow has no event. The check shows it as a difference. |
| An agent writes a summary for the panels | Good text | It costs tokens, can be incorrect, and becomes old |

## Decision 4 - Close an old decision without its action

| Option | Advantages | Disadvantages |
|---|---|---|
| **After 28 days, close as `lapsed` and stop the work, selected** | The limit of 30 days is certain, and nothing risky occurs. | Correct work can stop. One button opens it again. |
| Apply the recommendation | The work continues | It can merge, delete, or spend without the user |
| Only remind | No change | A question can stay without an end |

## Decision 5 - Percentiles before machine learning

| Option | Advantages | Disadvantages |
|---|---|---|
| **Percentiles of similar finished tasks, selected** | It operates from five samples, and each person can check it. | It does not use the text of the task. |
| Trained model now | It can use more fields | The present record has 15 tasks with tokens. This is not sufficient for a test. |
| Estimate of an agent | It uses the text of the task | It costs tokens, and its error is not known |

## Consequences

- The event record gets six new events and new fields, and [`../fleet-ledger.md`](../fleet-ledger.md) describes each one when it is built.
- The rule for the level of a claim changes only if the user accepts it.
- The data scripts of the panels move into this repository. Private name lists do not move.
- A reader of the event record must keep its position, because the file grows without a limit.
