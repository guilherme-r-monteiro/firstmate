# Panel back end

Status: proposed on 2026-12-27. Nothing in this document is built, and the user validates it before any build.
This document owns the records, the data flow, and the infrastructure of the five panels: Work, Actions, Health, Knowledge, and Harness.
[`../decisions/0012-panel-back-end.md`](../decisions/0012-panel-back-end.md) owns the reasons.
Each present record keeps its owner document, and this document names only what it adds.
All example values are invented.

## Summary

- The panels show only what the agent flow records. No person and no agent writes panel content.
- The present records already give most values. The largest defect is that fields stay empty, not that a system is absent.
- One read-only script joins the records of all homes into one data set, with one part for each tenant.
- The user reads that data set in the panels. The Orchestrator, the Scrum Masters, and the leads read it with one command.
- There is no database, no server, and no new permanent process. The present timer of one minute runs the script.
- Each open decision gets a clock that a new check cannot reset. No decision gets to 30 days without a recorded act.
- Each work gets a forecast of time and tokens from finished work of the same type, when five samples exist.
- Fifteen build steps give one visible result each. The first three make the present records complete.

```mermaid
flowchart LR
  subgraph Flow[Agent flow]
    O[Orchestrator] --> S[Scrum Master] --> L[Lead] --> W[Worker or reviewer]
  end
  Flow -->|scripts write facts| R
  subgraph R[Records, one owner each]
    E[(Event record)]
    H[(Held decisions)]
    C[(Context store)]
    U[(Uptime record)]
    G[(Git files)]
  end
  R --> P[fm-panel-data.sh<br/>read only]
  P --> D[(One data set<br/>one part per tenant)]
  D --> V[Five panels: user]
  D --> A[One command: Orchestrator,<br/>Scrum Masters, leads]
  V -->|fm-panel-action.sh| X[Owner script of the record]
  X --> R
```

## Rules

1. A script writes each number, time, state, and total. An agent never writes one for a panel.
2. An agent can give a key or select a value from a closed list, as part of an order that it makes. The owner script refuses the order without it.
3. A short text in a panel is a text that the flow already needed: the title of the item, the question of the decision, or the text of the last event.
4. One fact has one record. A second record of the same fact is not permitted.
5. A value without a record shows `not recorded`. It is never zero, and it is never a guess.
6. Each value has the time of its reading. A reading that is older than three intervals shows as old.
7. A state is calculated from facts at each reading. No state is saved for a panel.

## Requirements

| Identifier | Requirement | Component |
|---|---|---|
| `REQ_PanelData_Sources` | Each panel value shall come from a record of the agent flow. | [Values](#values-of-the-five-panels) |
| `REQ_PanelData_NoHandWork` | When a flow step occurs, its script shall write the record without an additional step of an agent. | [Gaps](#gaps-and-the-records-that-fill-them) |
| `REQ_PanelData_OneSet` | The panels and the agents shall read the same data set. | [One data set](#one-data-set-for-four-readers) |
| `REQ_PanelData_NoWorker` | The data set shall not be available to a worker. | [One data set](#one-data-set-for-four-readers) |
| `REQ_PanelData_Kpi` | Each KPI shall show its value, its sample size, and its target. | [KPIs](#kpis) |
| `REQ_PanelData_Forecast` | When a task starts, the start script shall record its forecast or the reason for no forecast. | [Forecast](#forecast-of-time-and-tokens) |
| `REQ_PanelData_Motion` | No open decision shall get to 30 days without a recorded act. | [Motion](#motion-of-decisions) |
| `REQ_PanelData_RealWork` | If a record and the live process disagree, the panel shall show the difference. | [Real work](#the-work-shown-is-the-real-work) |
| `REQ_PanelData_Actions` | Each button shall call the owner script of its record, or show `not connected`. | [Actions](#actions-that-are-not-connected) |
| `REQ_PanelData_Tenant` | No data file shall contain records of two tenants. | [Separation](#separation-of-company-and-personal-data) |
| `REQ_PanelData_Laptop` | A company record shall not leave the laptop without an approval. | [Separation](#separation-of-company-and-personal-data) |
| `REQ_PanelData_Memory` | The data script shall stay below 300 MB of memory. | [Infrastructure](#infrastructure) |

## What exists now

These facts come from a read-only check of the scripts and the live records on 2026-12-27.

| Record | Owner document | State found |
|---|---|---|
| Event record of each home, `state/fleet-ledger.jsonl` | [`../fleet-ledger.md`](../fleet-ledger.md), [`event-record.md`](event-record.md) | Active. The start event has no type, tenant, item, or account. |
| Held decisions | [`0001`](../decisions/0001-decisions-and-work-panels.md) | Active, with classes, time limits, and a check of expired limits |
| Work state, `bin/fm-fleet-snapshot.sh --json` | The header of the script | Active, with the cause of a stop |
| Uptime record, `state/uptime/` | [`uptime-signal.md`](uptime-signal.md) | Active for the agents and for one computer |
| Daily KPI note | [`uptime-signal.md`](uptime-signal.md#the-daily-note) | Active |
| Context store: items, recurring work, claims | [`knowledge-base.md`](knowledge-base.md) | Active. An item has no kind, no project, and no link to its request. |
| Contract and result of a worker | [`worker-contract.md`](worker-contract.md) | Built. Few workers use the message script, because their instructions do not name it. |
| Worker types and charters | [`worker-types.md`](worker-types.md), [`../fork/charters/README.md`](../fork/charters/README.md) | Text for all types. A machine-readable file exists only for some types. |
| Data scripts of the installed panels | None | They run each minute from a folder without version control and without tests of this repository. |

Of 77 cleaned up tasks, 19 have the final event, because the event is newer than many of them.
Of these 19, 15 have tokens, 12 have a result, 10 have an item, and 6 have a type.
None of them has a tenant or an account.
The settings `config/account-labels`, `config/item-rule`, and `config/progress-sweep` are absent in the main home.

## Values of the five panels

The reader of each record is `fm-panel-data.sh`.
The column "Readers" shows who gets the value from it: **U** user, **O** Orchestrator, **S** Scrum Master, **L** lead.
The last column names the [gap](#gaps-and-the-records-that-fill-them) when the record is missing or not complete.

### Work

| Value | Record | Writer | Readers | Gap |
|---|---|---|---|---|
| Kind of work: quick, project, recurring, or fault | Item, `kind` | `fm-context.sh`, from the order of the Scrum Master | U O S L | G5 |
| Project: name, goal, start date, end date | Project note in the context store | `fm-context.sh` | U O S L | G5 |
| Project: stages and their state | Items with this `project` and `stage` | `fm-context.sh` | U O S L | G5 |
| Project: date of each stage | Forecast of its open tasks | `fm-spawn.sh`, `fm-panel-data.sh` | U O S L | G1 |
| Project: tasks, time worked, tokens | Event record, by item | `fm-fleet-ledger.sh` | U O S L | G1, G2 |
| Project: tasks approved in version 1 | `task.reviewed` | `fm-message.sh` | U O S L | G3 |
| Name of the task | Backlog task and item title | `fm-tasks-axi.sh`, `fm-context.sh` | U O S L | - |
| Lead | Home that owns the task | `fm-spawn.sh` | U O S L | - |
| Worker type | `task.dispatched` | `fm-spawn.sh` | U O S L | G1 |
| Computer | `task.dispatched` | `fm-spawn.sh` | U O S L | G1 |
| Step Order | `task.dispatched` | `fm-spawn.sh` | U O S L | - |
| Step Work | `task.status` and the live process | `fm-fleet-ledger.sh`, `fm-crew-state.sh` | U O S L | - |
| Step Result | `task.pr_ready`, or the result message | `fm-pr-check.sh`, `fm-message.sh` | U O S L | G2 |
| Step Check | `task.reviewed`, `task.merged` | `fm-message.sh`, `fm-pr-merge.sh` | U O S L | G3 |
| Tasks that come before it | Backlog dependencies | `fm-tasks-axi.sh` | U O S L | - |
| Short fact and four facts | Last event, start time, links, forecast | `fm-fleet-ledger.sh` | U O S L | G1 |
| Cause of a stop | [Table of causes](#cause-of-a-stop) | The script that stopped the task | U O S L | - |
| Recurring: name, owner, timer, steps, links | Recurring note, and the timer of the system | `fm-context.sh`, systemd | U O S L | G6 |
| Recurring: last 7 runs, time, result, result links | `recurring.run` | `fm-fleet-ledger.sh` | U O S L | G6 |
| Recurring: next run | Timer of the system | systemd | U O S L | - |
| Recurring: steps with time | Tasks of that run, else one step | `fm-fleet-ledger.sh` | U O S L | G6 |
| Fault: cause, time since start | First failed event or failed run | `fm-fleet-ledger.sh` | U O S L | G5, G6 |
| Closed cards | `task.finished`, `task.cleaned_up` | `fm-teardown.sh` | U O S L | G2 |

### Actions

| Value | Record | Writer | Readers | Gap |
|---|---|---|---|---|
| Name, decide or do, date, details | Held decision | `fm-captain-hold.sh` | U O S L | - |
| Group: Now, Let it cook, Hand it back, Decided for you | Calculated `quadrant` | `fm-captain-hold.sh` | U O S L | - |
| Urgency | `deadline`, `blocks`, age | `fm-captain-hold.sh` | U O S L | - |
| Impact | `class`, `undo_cost`, and the number of tasks in `blocks` | `fm-captain-hold.sh` | U O S L | - |
| Why the user | `class`, else a closed reason `why_user` | `fm-captain-hold.sh` | U O S L | G11 |
| Recommendation with its reason, other answers | Options of the question | `fm-captain-hold.sh` | U O S L | - |
| Project or recurring work, area | `item` of the held task | `fm-captain-hold.sh` | U O S L | G11 |
| Stack | Project of the held task | `fm-tasks-axi.sh` | U O S L | - |
| Link to the change | `links` of the question, or `task.pr_ready` | `fm-captain-hold.sh` | U O S L | - |
| Waiting task in Work | `blocks` | `fm-captain-hold.sh` | U O S L | - |
| Step of the user in recurring work | One held decision of kind "do" for each step | `fm-captain-hold.sh` | U O S L | G11 |
| Days without motion | `last_motion` | `fm-captain-hold.sh` | U O S L | G11 |
| State of an answer: saved, sent, applied | Receipt | `fm-inbox.sh` | U O | - |

### Health

| Value | Record | Writer | Readers | Gap |
|---|---|---|---|---|
| Used now, renewal, limiting window, per account | `quota` line | `fm-uptime.sh` | U O S L | G7 |
| Ideal use now | Calculated from the window and the clock | `fm-panel-data.sh` | U O S L | G7 |
| Forecast at the renewal | Calculated from the `quota` lines | `fm-panel-data.sh` | U O S L | G7 |
| Windows before: used, lost, time empty | `quota` lines, and the daily KPI note after 8 days | `fm-uptime.sh`, `fm-kpi-note.sh` | U O S L | G7 |
| Use by agent, 5 hours and week | `task.finished`, `agent.day` | `fm-fleet-ledger.sh` | U O S L | G2, G8 |
| Night: planned blocks, computer, idle time | `night.planned` | `fm-night-plan.sh` | U O S L | G9 |
| Night: done and failed | `task.finished` of the planned tasks | `fm-fleet-ledger.sh` | U O S L | G2, G9 |
| Part of the week used at night | `quota` lines at 00:00 and 08:00 | `fm-uptime.sh` | U O S L | G7 |
| Time at which all was ready | Last end of a planned block | `fm-panel-data.sh` | U O S L | G9 |
| Waits for the user | Held decisions | `fm-captain-hold.sh` | U O S L | - |
| Laptop: time on, 7 days, memory, processor, disk | `machine` line | `fm-capacity.sh` | U O S L | - |
| Other computers: now | Direct reading | Present panel script | U O L | - |
| Other computers: 7 days | `machine` line with the name of the computer | `fm-uptime.sh` | U O L | G10 |
| Agents on each computer, and the task of each | `task.dispatched`, uptime record | `fm-spawn.sh`, `fm-watch.sh` | U O S L | G1 |

### Knowledge

| Value | Record | Writer | Readers | Gap |
|---|---|---|---|---|
| Subject, claim, kind, dates | Claim note | `fm-context.sh` | U O S L | - |
| Label: verified or inferred | Calculated level: `confirmed` is verified, and each other level is inferred | `fm-context.sh` | U O S L | - |
| Evidence | Evidence lines of the claim | `fm-context.sh` | U O S L | G12 |
| Link to the newer claim | `replaces` | `fm-context.sh` | U O S L | - |
| Links between claims | Calculated: same subject, or same origin | `fm-panel-data.sh` | U O S L | G12 |
| Preferences | Preference files of the home | The user, or an approved change | U O S L | G12 |
| Code style and architecture | Tracked files on the default branch | Git | U O S L | - |
| Design systems | Subject note that names the files and the board | `fm-context.sh` | U O S L | G12 |
| Presentations that use a design system | `design_system` in the contract | `fm-brief.sh` | U O S L | G12 |
| Form fields of Add | Closed lists of `fm-context.sh` | `fm-context.sh` | U | - |
| State of a proposal | Proposal file and its commit | `fm-panel-action.sh`, `fm-context.sh` | U S | G14 |

### Harness

| Value | Record | Writer | Readers | Gap |
|---|---|---|---|---|
| Tasks, ended, merged | Event record | `fm-fleet-ledger.sh` | U O S L | - |
| Ended without a question | `task.status` with `needs-decision` or `blocked` | `fm-fleet-ledger.sh` | U O S L | - |
| First result in 30 minutes, merge time | Times of the events | `fm-fleet-ledger.sh` | U O S L | - |
| Tokens per task, item, and type | `task.finished` | `fm-fleet-ledger.sh` | U O S L | G2 |
| Proofs passed, versions until approval | `task.reviewed` | `fm-message.sh` | U O S L | G3 |
| Valid result messages, records with a type | `task.finished` | `fm-message.sh`, `fm-fleet-ledger.sh` | U O S L | G2 |
| Tasks that stopped early, refused starts | `task.start_refused`, status key `early-stop` | `fm-spawn.sh`, `fm-early-stop.sh` | U O S L | - |
| Interventions, items that come back, time from order | `message.sent`, item history | `fm-send.sh`, `fm-context.sh` | U O S L | G4, G5 |
| Correct owner of a request | Changes of `lead` in the item history | `fm-context.sh` | U O S L | G4 |
| Plans without a correction | Number of contract versions | `fm-message.sh` | U O S L | G2 |
| KPIs of Scrum Masters and leads | The same events, by home | `fm-kpi-note.sh count` | U O S L | G8 |
| Hierarchy and responsibilities | `rasci` in the type file | Git | U O S L | G13 |
| Skills, hooks, scripts, and agents of each type | Type file and `fm-inventory.sh` | Git, `fm-inventory.sh` | U O S L | G13 |
| Rules, their state, and their link | Tracked files at the commit in use | Git | U O S L | G13 |
| Improvements | Git history and lessons in `task.finished` | Git, `fm-fleet-ledger.sh` | U O S L | G2 |
| Targets | One tracked list of targets, copied without a change | Git | U O S L | G13 |

### Cause of a stop

One stop has one cause, and the first correct row applies.

| Cause in the panel | Condition |
|---|---|
| Decision | An open held decision has this task in `blocks`. |
| Resource | The last start was refused for memory or quota, or an early-stop record exists. |
| Previous task | An open dependency exists in the backlog. |
| Failure | The last event is `failed`, or the process ended without a final event. |
| Lead | The last event is `needs-decision` or `blocked`, and no held decision exists. |
| No recorded cause | No other row applies. The [progress sweep](#the-work-shown-is-the-real-work) then asks the owner. |

## Gaps and the records that fill them

Each row adds one record or some fields, and a script of the normal flow writes it.
The event record gets the new events, because each reader must already ignore an unknown event.

| Gap | Record | What starts the write | Why the present record is not sufficient |
|---|---|---|---|
| G1 | `task.dispatched` gets `type`, `tenant`, `item`, `effort`, `account`, `machine`, and `forecast`. A new event `task.relaunched` has the same fields. | `fm-spawn.sh` | The values exist at the start, but the cleanup deletes them. |
| G2 | `task.finished` gets its empty fields, and also `contract_version`, `sessions`, `context_peak`, and `compactions`. | `fm-teardown.sh`, after activation of the labels and the message script | The fields exist, but their sources are often absent. |
| G3 | New event `task.reviewed` with `of`, `head`, and `verdict` | `fm-message.sh`, at each proof message | `result.json` keeps only the last proof. |
| G4 | New event `message.sent` with `kind`, `to`, `item`, `request`, and `answers`, without the text | `fm-send.sh`, after a confirmed delivery | The reply record is for recovery, and it has no item. |
| G5 | The item gets `kind`, `request`, `project`, `stage`, and `repairs`. A project note gets `goal`, `start`, and `end`. | `fm-context.sh set`, which refuses a new item without `kind` | Nothing connects an item to its request, its project, or the item that it repairs. |
| G6 | New event `recurring.run` with the name, start, end, result, and result link | The end of the system unit, with `ExecStopPost`. For work of an agent, its result message. | The system shows only the last run. |
| G7 | New line kind `quota` in the uptime record: account label, window, used part, and renewal time | The present reading each 5 minutes, and a fixed reading at 00:00 and 08:00 | The present reading replaces the one before it. |
| G8 | New event `agent.day` for each permanent agent: tokens, account label, context peak, and new starts | The daily KPI run | A lead and a Scrum Master never finish, so they have no `task.finished`. |
| G9 | New event `night.planned` with the task, computer, account label, planned start, and expected time | `fm-night-plan.sh`, at a fixed time in the evening | No record of a plan exists. |
| G10 | `machine` line for each other computer | The present reading each minute | The present reading replaces the one before it. |
| G11 | The held task gets `item`, `why_user`, and the calculated `last_motion`. | `fm-captain-hold.sh` | A decision has no link to its item, and its age is not a motion. |
| G12 | An `address` for each origin, calculated from its form. `design_system` in the contract of a design or a presentation. An identifier for each heading of a preference file. | `fm-panel-data.sh`, `fm-brief.sh` | An origin `task:` opens nothing, and no use of a design system is recorded. |
| G13 | A `type.json` for each worker type and charter, with `rasci` | Git, at a merge | Only some types have the file. The responsibilities are a table for people. |
| G14 | A proposal file for a change of knowledge | `fm-panel-action.sh` | No command goes from the panel to the store. |

Example of a start event after G1:

```json
{
  "v": 1,
  "ts": 1798030000,
  "event": "task.dispatched",
  "task": "service-schemas-a",
  "kind": "ship",
  "type": "back-end@v1",
  "tenant": "personal",
  "item": "personal/items/service-schemas",
  "effort": "low",
  "account": "label-a",
  "machine": "computer-a",
  "forecast": {
    "minutes": { "low": 20, "middle": 35, "high": 80 },
    "tokens": { "low": 900000, "middle": 1700000, "high": 4200000 },
    "sample": 12,
    "basis": "type"
  }
}
```

### Present scripts first

| New part | Why a present part cannot do it |
|---|---|
| `bin/fm-panel-data.sh`, with its Python program | The present data scripts are outside version control. They move into this repository, and the join and the tenant rule get tests. |
| `bin/fm-panel-action.sh` | Each button needs one closed list of actions and one check. It calls only present owner scripts. |
| `bin/fm-forecast.sh` | No script compares finished tasks. |
| `bin/fm-night-plan.sh` | No script orders the ready tasks for a period. |

All other work is a new field, event, or line in a present script.

## One data set for four readers

`fm-panel-data.sh build` reads the records and replaces the files.
`fm-panel-data.sh show --for <role> --panel <panel>` prints a short text or JSON for an agent.

| File | Content |
|---|---|
| `state/panel/personal/data.json` | Work, Actions, Knowledge, and Harness of the personal tenant |
| `state/panel/company/data.json` | The same for the company tenant |
| `state/panel/shared/data.json` | Computers, quota by account label, worker types, rules, and totals without a task name |
| `state/panel/unknown/data.json` | Records without a tenant |

- Each part of a file has `at`, `data`, and `fault`, as the present panel files have.
- Each file has a schema name. A reader refuses an unknown schema.
- The script writes a new file and renames it, so a reader never sees half a file.
- Each tenant has its own folder, because the [tenant limit](tenant-separation.md#file-view) can show a folder whose files are replaced.

| Reader | How | Gets |
|---|---|---|
| User | Panels | All files, one tenant at a time |
| Orchestrator | `show_state` with the new subject `panel` | All files |
| Scrum Master | `show --for scrum-master` | Its tenant and the shared file |
| Lead | `show --for lead` | The items of its home, for both tenants, and the shared file |
| Worker or reviewer | - | Nothing. The script refuses this role, and the tenant limit does not show the folder. |

The refusal of a role is a guard against an error, because all agents have the same system user.
Only the [tenant limit](tenant-separation.md) is a boundary of the operating system.
A worker without that limit can open the folder, and this risk stays until the limit is active for all workers.

`show` prints 40 lines at most and names the number of lines that it left out.
An agent thus reads a short answer and not a complete file.

### Data flow of one task

```mermaid
sequenceDiagram
  participant U as User
  participant O as Orchestrator
  participant S as Scrum Master
  participant L as Lead
  participant W as Worker
  participant R as Reviewer
  participant E as Event record
  U->>O: request
  O->>S: fm-send.sh
  Note over E: message.sent
  S->>S: fm-context.sh set, with kind and request
  S->>L: order with the item
  L->>W: fm-spawn.sh
  Note over E: task.dispatched with the forecast
  W->>L: fm-message.sh result
  Note over E: task.status
  L->>R: fm-spawn.sh
  R->>L: fm-message.sh proof
  Note over E: task.reviewed
  L->>E: merge and cleanup
  Note over E: task.merged, task.finished
  S->>S: item state done
```

## KPIs

The targets are accepted, and this design does not change them.
A KPI shows `not recorded` until its first complete sample, and it always shows the sample size.

| KPI | Target | Calculation | Needs |
|---|---|---|---|
| Interventions of the user per accepted item | 1 at most | Answers of the user to held decisions, plus `message.sent` of the kind `decision`, by item. A merge approval does not count. A message with `answers` does not count again. | G4, G11 |
| Works that pass the first proof | 8 of 10 | Examined tasks whose first `task.reviewed` is `pass`, divided by all examined tasks | G3 |
| Accepted items that come back in 14 days | 1 of 20 at most | Items with `repairs`, made not more than 14 days after the end of the first item | G5 |
| Time from order to accepted result | Median of 24 hours at most | From `message.sent` of the `request` to the commit that sets the item to `done` | G4, G5 |
| Tokens per accepted item | The user sets it after 20 complete items | Sum of `task.finished` by item | G1, G2 |

- The history of an item is its Git history in the context store. A second record of the states is not necessary.
- An item without `request` uses the time of its first commit, with the mark "not before".
- An intervention in the terminal of a worker leaves no record. The KPI is thus a lowest value, and the panel says so.
- Each KPI exists for the flow, for each lead, and for each worker type, from the same events.
- `fm-kpi-note.sh` calculates the KPIs one time each day. The panel reads the note, so no second calculation exists.
- The token KPI does not include the permanent agents. `agent.day` shows their use separately.

### Forecast of time and tokens

`fm-forecast.sh` reads the last 30 finished tasks that are similar to the new task.
Similar means the same worker type and effort, then the same worker type, then the same kind of task.
The first group with five samples or more gives the forecast.

| Part | Rule |
|---|---|
| Low, middle, high | The 20th, 50th, and 80th percentile |
| Time | From the start to the first final result, minus the time of open decisions |
| Tokens | Sum of the four counts of the event record |
| No forecast | Fewer than five samples. The panel shows "not recorded" and the number of samples. |
| Record | `forecast` in the start event, before the work starts, so nobody can change it after the result |
| Quality | Each day: the part of finished tasks between low and high. The aim is 6 of 10. |

- The present record has 15 tasks with tokens and 6 with a type, all of the type `reviewer`. Only this type can have a forecast by type now.
- The forecast is not a limit. A limit is the `budget` of the [contract](worker-contract.md).
- The high value is the proposed budget, after the quality is correct for 20 tasks of the type.
- Cached input is most of the sum. The provider does not publish its effect on the quota, so tokens do not become a part of the quota.
- Machine learning starts only when 200 complete tasks exist. It replaces the percentiles only when it is better on the newest 40 tasks.

## Motion

### Motion of decisions

A motion is an answer, a new date from the user, or a close with a reason.
A reminder and a new check are not a motion, so they do not reset the clock.
The present time limits of [`0001`](../decisions/0001-decisions-and-work-panels.md) stay.

| Age without motion | What the script does |
|---|---|
| 24 hours, for a question that is only a status line | It makes the held decision with `adopt`, or it asks the lead for a correct question. |
| 3 days | The present check asks the owner: is the question still necessary? The owner keeps, changes, or closes it. |
| 7 days | The owner must make the question smaller, or say that it cannot. |
| 14 days | The question moves to the top of Actions, with its age and its blocked tasks. The present state `aged` starts here. |
| 21 days | The card shows three answers: accept the recommendation, give a date, or stop the work. |
| 28 days | The script closes the question as `lapsed` and stops the work that waited. It does not apply the recommendation. |

- `lapsed` is safe for a merge, a deletion, a credential, an external action, and money, because nothing occurs.
- The card stays in Decided for you for 30 days, and one button opens the question again.
- A date from the user starts the clock again on that date. One date can be 30 days away at most.
- The clock of each home runs in its watcher. When a home cannot be read, Actions shows the home and the age of its last reading.
- A computer that was off runs the check at its next start.
- On 2026-12-27, the list had 41 open questions, and the oldest one was 15 days old. Four more questions were only status lines.

### The work shown is the real work

- "Running" needs two facts: a start event and a live process that was seen in the last three minutes.
- A start event without a process shows "stopped" with its cause.
- A process without a start event shows "not in the record", so work outside the flow is visible.
- An item with the state `doing`, without a task, a date, or an open decision, shows "no activity".
- The present progress sweep then asks the owner for a reason. It needs its activation.
- `fm-panel-data.sh check` compares the data set with the live processes and with the records of each home. It prints each difference.
- The Health panel shows the time of the last check and the number of differences.

## Actions that are not connected

The panel calls `fm-panel-action.sh <action> --request-id <id>`, with the data as JSON on standard input.
The script accepts only the actions of this table and checks each field.

| Action | Panel | What it does | Safety limit |
|---|---|---|---|
| Accept, other answer | Actions | Present command `decide` of `fm-captain-hold.sh` | A merge answer names the exact commit. A changed question refuses the answer. |
| Later | Actions | Hold with a date | 30 days at most for each date |
| Veto | Actions | Present command `veto` | Only in its time window, and only for a decision that the user did not make |
| Undo | Actions | The panel waits 10 seconds before it sends the answer. After that, a new command `reopen` makes the question again. | `reopen` refuses when the work already started or when the class cannot be undone. |
| Study first | Actions | A request to the Scrum Master for a researcher. The question stays open and shows "in study". | The clock of the decision continues. |
| Move to Company, move to Personal | Actions | A request to both Scrum Masters. The old item closes with a link to the new one. | The card shows the exact fields that move, and the user approves them. A move from company to personal always needs this approval. |
| Confirm | Knowledge | Proposal: evidence line `told user` | The proposal names the text of the claim. A changed claim refuses it. |
| Contest | Knowledge | Proposal: evidence line against the claim, with a reason | The claim shows as inferred until it is settled. Nothing is deleted. |
| Add | Knowledge | Proposal: new claim with a subject and a kind | The present check of similar claims and private data applies. |
| Answer | Knowledge | Proposal: a claim that answers an open question | The same check applies. |
| Settle | Knowledge | Proposal: `replace`, or closing evidence | It names the two claims. The old claim stays in the history. |
| Change a preference | Knowledge | A held decision with the exact change | Only the approved text goes into the preference file. |

- A proposal is one file in the home of the Scrum Master of the tenant. That Scrum Master stays the only writer of claims.
- The Scrum Master runs one fixed command for each proposal, so it interprets no text.
- The panel shows "sent", then "saved" with the commit, or "refused" with the reason.
- The request identifier makes a second click harmless.
- Text from the panel is always data. No action puts it into a shell command or an instruction.
- Work and Health have no action that starts, stops, or deletes work. Harness is only for reading.
- An agent on the same computer can call the same script. A hook refuses this for agents, and each record says `by=panel`.
- That hook is a guard and not a boundary. A merge thus still needs all checks of `fm-pr-merge.sh`.

## Infrastructure

```mermaid
flowchart TB
  subgraph Laptop
    T[Present timer, each minute] --> B[fm-panel-data.sh build]
    B --> F[(state/panel)]
    F --> P[Panels in the desktop application]
    M[Present monitor and watcher] --> R[(Records of the local homes)]
    R --> B
  end
  subgraph Others[Other computers]
    H[(Records of the homes<br/>personal tenant)]
  end
  H -->|read by SSH, in one direction| B
  Q[Quota service of the provider] -->|each 5 minutes| B
```

| Part | Computer | Time | Memory | When it stops |
|---|---|---|---|---|
| `fm-panel-data.sh build` | Laptop | Each minute, at the lowest priority | 28 MB for the program and 62 MB peak for its unit, **measured** on the present script. 100 MB after the change, **estimated**. The unit limit stays 300 MB. | The files stay, and each value shows as old after three intervals. The next run repairs all. |
| Panels | Laptop | While the application is open | 136 MB, **measured**. No increase, **estimated**. | No data is lost. |
| `fm-panel-data.sh show` | Computer of the agent | On request | 25 MB for less than 1 second, **estimated** | The agent reads the present commands. |
| `fm-panel-action.sh` | Laptop | At a click | 25 MB for some seconds, **estimated** | The request file stays and is sent again with the same identifier. |
| Watcher of each home | Computer of the home | Permanent, present | 14 to 16 MB for each home, **measured** | The [wedge alarm](../wedge-alarm.md) starts. The events of the scripts continue. |
| Machine monitor | Each computer with agents | Permanent, present | 3 MB, **measured** | The uptime record shows the gap as unknown. |
| `fm-forecast.sh` | Computer of the home | At a start | 25 MB for less than 1 second, **estimated** | The start continues without a forecast, and the reason is recorded. |
| `fm-night-plan.sh` | Laptop | One time each evening | 25 MB for some seconds, **estimated** | The plan is absent, and Health shows it. |

- The laptop had 15 GB of memory, 5 GB available, and 94 percent of its swap in use, **measured** on 2026-12-27.
- An agent session used 257 to 325 MB, **measured**. The new parts together use less than one session.
- No new part stays in memory. This is the reason to refuse a database server and a web server.
- When a reading is not complete after 50 seconds, the timer stops it, and the last files stay.
- When another computer does not answer, only its part shows a fault. The other parts continue.
- When the quota service does not answer, no line is written, and the panel shows the last reading with its age.

### Size and copies of the history

- The largest event record grew to 3.7 MB in 5.5 days, **measured**. This is 240 MB each year, **estimated**.
- A complete reading took 0.02 seconds and 10 MB of memory, **measured**. After one year it takes 2 seconds, **estimated**.
- The script thus keeps its last position and the daily totals, and reads only new lines each minute.
- A complete reading goes line by line, and it makes the totals again from nothing.
- The records are the history, and the files in `state/panel/` are not. A lost panel file costs one minute.
- The event record has no second copy now. One daily local copy, kept for 30 days, protects it from an incorrect write.
- That copy does not protect against a lost disk. A copy on another computer is a [decision of the user](#decisions-of-the-user).

## Separation of company and personal data

| Rule | How |
|---|---|
| The tenant comes from the record | The script uses only `tenant` of the task, the item, or the store. It never uses a word of a title. |
| One file for each tenant | A test puts one invented record of each tenant in the sources and compares each file. |
| No tenant means the strict rule | The record goes to the `unknown` file, stays on the laptop, and goes to no Scrum Master and no lead. The panel shows only its count and home. |
| Company data stays on the laptop | The script has no command that sends a file. It reads other computers and never writes to them. |
| Each reader gets its part | [`tenant-separation.md`](tenant-separation.md) shows only the folder of the tenant to a Scrum Master. |
| Shared values have no task data | The shared file has account labels, computer names, times, and totals. It has no title, item, client, or link. |
| Logs contain no content | An error text names the record and the field, not the value. |

- The present panel scripts guess the tenant from words when a record has none. This design removes the guess after G1.
- The folder `state/panel/` permits access only to its owner, and Git ignores it.
- A lead serves both tenants, so it is the one role that can mix them. Its output to a Scrum Master names one item, and thus one tenant.
- An account and a tenant are two different fields.
  Use of an account by the other tenant shows only as a total, without a task name.
- The night plan reads the permitted accounts from private configuration.
- This design does not include an export of company data. A later export needs its own approval for each field.

## Context control: for discussion only

This section is a proposal, and no build step contains it.
The proposal is a limit of 100,000 tokens of context for each agent, and a new start without lost work.

### What the measurement shows

The sample is 267 sessions of the last 14 days that started from a launch message, on one computer.

| Value | Result, measured |
|---|---|
| Context at the first answer | Median 68,000 tokens, highest 74,000 tokens |
| Highest context of a session | Median 163,000 tokens |
| Sessions above 100,000 tokens | 197 of 267 |

The start text alone uses two thirds of the limit.
A limit of 100,000 tokens thus leaves approximately 32,000 tokens for work, and it causes many new starts.
A smaller start text must come first, or the limit costs more than it saves.

### Proposed mechanism

```mermaid
stateDiagram-v2
  [*] --> Normal
  Normal --> Prepare: 80,000 tokens
  Prepare --> Normal: task ends before the limit
  Prepare --> Saved: open work is in the records
  Saved --> NewStart: 100,000 tokens and no open tool call
  NewStart --> Normal: the new session reads the records
```

| Part | Proposal | Present part |
|---|---|---|
| Measurement | Size of the last request, at each prompt | `fm_warm_compact_context_tokens`, session list of the task |
| Record for each worker | `state/<id>.sessions`, `context_peak`, `compactions`, and `task.relaunched` with the reason `context` | Session list exists |
| Save before the new start | A short handoff: goal, contract version, commit, checks that ran, next step, and open questions | `fm-control.sh relaunch --note-file` for a worker, `fm-secondmate-restart.sh` for a lead |
| No lost work | The new start is refused with an uncommitted change that the handoff does not name, or with an open question that has no record | New check |
| No work again | The new session reads the handoff and the last checks, and does not read the complete source again | The launch message |
| Between agents | Messages carry an identifier, metadata, and call counts. The content stays in the record. | `fm-message.sh` |

### Questions for the discussion

1. Is 100,000 tokens a limit for a new start, or a warning until the start text is smaller?
2. Does the limit apply first to the permanent agents or to the workers? The recommendation is the permanent agents, because they never finish.
3. Is compaction permitted between tasks, or only a new start?
4. How much repeated reading does a new start cause? A test with ten real tasks must measure it first.

## Build steps

Each step is one PR or one private change, and it needs the steps in the column "Needs".
The proof uses real work, and invented records only for the refusals.

| Step | Needs | Work | Result | Proof |
|---|---|---|---|---|
| S1 | - | Name the message script in the worker instructions. Put type, tenant, item, effort, account, and computer in the start event. Add `task.relaunched`. (G1, G2) | Each new task shows its type, computer, and item. | Ten new tasks in sequence have all fields, and one new start has its event. |
| S2 | S1 | Private: make the account labels and turn on the item rule and the progress sweep, after the approval of the user. | Tokens and tasks have an account and an item. | Ten finished tasks have an account, a tenant, and tokens. A start without an item is refused. |
| S3 | - | Move the data scripts into this repository. Write the tenant files, `show`, and `check`. | One data set, and the present panels read it without a visible change. | A test finds no record in the file of the other tenant. The unit stays below 300 MB. `check` finds a planted difference. |
| S4 | S1 | Add `task.reviewed`. Add `message.sent`. (G3, G4) | Versions until approval, and the time of the order | One real task with two versions shows "approved in version 2". |
| S5 | S4 | Add the item fields and the project note. (G5) | Work shows projects, faults, and quick work. | A new item without a kind is refused. One request connects to its item and its tasks. |
| S6 | S3 | Add the motion clock, `item`, `why_user`, and `lapsed`. (G11) | Each decision shows its days without motion. | With a changed clock, one question goes through each age. At 28 days, nothing is applied. |
| S7 | S3 | Add `fm-panel-action.sh` with the answers, Later, Undo, Veto, and Study first. | The buttons of Actions operate. | Each action changes one record. A second click changes nothing. An old question is refused. |
| S8 | S3 | Add the `quota` and `machine` lines. (G7, G10) | Health shows the windows before and all computers for 7 days. | One complete renewal shows used and lost. A computer that is off shows a gap. |
| S9 | S3 | Add `recurring.run`. (G6) | Work shows the last 7 runs with their results. | One correct run and one failed run appear without an action of an agent. |
| S10 | S2, S4, S5, S6 | Add `agent.day` and the five KPIs to the daily note. (G8) | Harness shows each KPI with its sample. | A manual count of one week agrees with the panel. |
| S11 | S2 | Add `fm-forecast.sh` to the start. | Each task shows a forecast or the number of samples. | Of 20 finished tasks, the record shows how many are between low and high. |
| S12 | S7 | Add the knowledge proposals and the move between tenants. (G14) | The buttons of Knowledge operate. | Each action makes one commit of the Scrum Master. A changed claim refuses its proposal. |
| S13 | S3 | Add the addresses, the design-system field, and the identifiers of preferences. (G12) | Each piece of evidence opens, and preferences show. | Each link of the Knowledge panel opens its record. |
| S14 | S3 | Add `type.json` with `rasci` for each type and charter, and the list of targets. (G13) | Harness shows the hierarchy and the parts of each type. | The file and the table of responsibilities agree in a test. |
| S15 | S8, S11 | Add `fm-night-plan.sh`. (G9) | Health shows the plan of the night and its result. | One night shows planned, done, and idle time. No planned task waits for the user. |

```mermaid
flowchart LR
  S1 --> S2
  S1 --> S4 --> S5 --> S10
  S3 --> S6 --> S10
  S3 --> S7 --> S12
  S3 --> S8 --> S15
  S3 --> S9
  S3 --> S13
  S3 --> S14
  S2 --> S10
  S2 --> S11 --> S15
```

- S1 and S3 can start at the same time, because they change different files.
- Until a step is complete, its values show `not recorded`, and its buttons show `not connected`.
- To go back, turn off the new reader. The added events and fields stay, and each old reader ignores them.

## Limits

- The records start when their step is active. No step fills the past.
- The tokens of a task can still be `null` in the conditions of [`event-record.md`](event-record.md#when-the-tokens-are-null).
- The time that a person or an agent waits is not work time, and only recorded waits are removed.
- The panels show correct data only as fast as the readings: one minute for the laptop, and two minutes for another computer.
- The night plan proposes and records. A lead still starts each task with all normal checks.

## Decisions of the user

| No. | Question | Recommendation | Reason |
|---|---|---|---|
| 1 | Is this design of records, data flow, and infrastructure accepted? | Yes, start with S1 and S3. | They fill empty fields and put the present scripts under test. They add no service. |
| 2 | Do the account labels, the item rule, and the progress sweep become active? | Yes, in S2, after each open item has a key. | Without them, tokens per item, account, and tenant stay empty. |
| 3 | What occurs with a decision after 28 days? | Close it as `lapsed` and apply nothing. | The work stops visibly, and no risky action occurs without the user. |
| 4 | Does Confirm of the user make a fact "verified"? | Yes, for 90 days, with the evidence "user". | The user saw the exact text. The date asks for a new check. This changes one rule of the knowledge base. |
| 5 | Who starts the work of the night plan? | The leads, with the normal checks. | An automatic start needs a proof of the forecast first. |
| 6 | Does the history get a copy on another computer? | Yes for the personal tenant. Not for the company tenant. | A lost disk loses the personal history now. Company data needs its own approval. |
| 7 | Where do preferences stay? | In the present files. The panel reads them and proposes changes. | Only the user approves a change, and a second place would make two originals. |
| 8 | Which first step does the context control get? | Make the start text smaller and measure ten tasks. Then set the limit. | The start text alone uses 68,000 of the 100,000 tokens. |
