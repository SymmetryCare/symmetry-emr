# EMR backend spec: tasks 2.1, 2.2, 2.4, 2.5 and 2.6

Written 26 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma). Work from the branch
that has the recert decision work of 23 Dec (`vinod-dev`).

| Part | Task | What it does |
|---|---|---|
| 1 | 2.1 | An episode is 60 days from the SOC date, for every discipline |
| 2 | 2.2 | A completed recert creates the next episode; an ROC never does |
| 3 | 2.4 | An ROC in the last 5 days of the episode uses the combined ROC/Recert form |
| 4 | 2.5 | No ROC visit before the episode ends: discharge, then a new chart |
| 5 | 2.6 | The real LUPA threshold for each 30-day period |
| Appendix | | Recert decisions, built on 23 Dec. For reference; do not rebuild it |

Parts 1 and 2 are the same as in `emr-tasks-2.1-to-2.3-backend-spec.md`. If that
work is already done, check it against Parts 1 and 2 and report it as already
correct. Do not do it twice.

## How to work

1. Do the parts in order. Part 5 needs only Parts 1 and 2, so it can be done before
   Parts 3 and 4.
2. Make one commit or pull request per part, so each can be reviewed alone.
3. "Item 2" always means item 2 **of the same part**.
4. The code references come from a **25 July 2026 copy** of the backend. The real
   code is newer, so use them to find the right place, not as facts. Check today's
   code first, change only what is still wrong, and report the rest as already
   correct.
5. If the code contradicts this file, ask instead of guessing.
6. Keep existing API field names and response shapes. This file only adds fields,
   except where it says otherwise.
7. Dates are the clinic's wall-clock time in UTC fields. Use UTC methods, never
   `setDate` / `setHours`.
8. Find forms by **form id**, not by name. The names differ in case (`ROC/Recert`,
   `ROC/RECERT`).

**The backend developer does these steps, not the AI agent:**

- Run `prisma migrate deploy` on a server, after a backup.
- Run the data scripts with `--apply` (Part 1, item 6 and Part 2, item 7), after
  reading the dry run.
- Turn on the daily job (Part 4, item 1), after reading its dry run.
- Load the CMS threshold file on a server (Part 5, item 4).

At the end, send the frontend team one report that answers the "Report back" list
of each part.

## Form ids

| Form | RN / SN | PT | OT | ST | MSW |
|---|---|---|---|---|---|
| ROC | 6 | 7 | 8 | 9 | – |
| ROC/Recert | 10 | 11 | 12 | 13 | – |
| OASIS Discharge (Non-Visit) | 14 | 15 | 16 | 17 | – |
| Discharge Summary (Non-Visit) | 18 | 19 | 20 | 21 | 22 |
| Recert | 47 | 48 | 49 | 50 | – |

There is no non-visit discharge form for HHA or RD.

## Questions for the client

Work with the "until answered" column. Keep each rule in one place, so an answer
changes one line.

| # | Question | Until answered |
|---|---|---|
| Q1 | ROC in the window, but the episode's Recert OASIS is already **completed**: plain ROC? | Plain ROC |
| Q2 | HHA has no non-visit discharge form. Is nothing needed? | Give no form |
| Q3 | Only MSW or HHA is left on the case, so nobody can do the discharge OASIS. Who does? | Create no OASIS, return it in the job's report |
| Q4 | Do supervisory-only visits count toward the threshold? | Count what is counted today |

Already decided: a 30-day period that crosses January 1 uses the thresholds of the
second year, and a stay in an institution counts for 30 days (Part 5, items 4 and 5).

---

# Part 1. Task 2.1: Episode dates and 30-day periods

### Goal

An episode is **60 calendar days counted from the SOC date, and the SOC day is
day 1**. Every place that writes or reads episode dates must agree on this, for
every discipline.

| Period | Episode days | Date |
|---|---|---|
| First 30 | 1 to 30 | SOC to **SOC + 29** |
| Second 30 | 31 to 60 | SOC + 30 to SOC + 59 |
| Recert window | 56 to 60 | SOC + 55 to SOC + 59 |
| Episode end | 60 | **SOC + 59** |

These rules come from the client (calls of 22 and 23 Dec 2026).

### Read this first

The code references below come from a **25 July 2026 copy** of the backend. The
real code is newer, so use them to find the right place, not as facts about
today's code. Line numbers will not match.

Part of this may already be fixed. Episodes seen in the live app on 23 Dec ran
exactly 60 days (11/15/2026 to 01/13/2027 and 12/19/2026 to 02/16/2027).

So before you edit:

1. Search `src` for every write to the `Episode` table (`episode.create`,
   `episode.update`, `episode.upsert`, raw SQL) and for `+ 60`, `+ 59`, `+ 30`,
   `+ 29`, `RECERT_WINDOW_LEAD_DAYS`, `episodeTo` and `mid30`.
2. For each item in "What to change", note whether it is already correct.
3. Change only what is still wrong. If everything in an item is right, leave it
   and say so in your report.

### Decisions already made

- **All disciplines share the SOC dates.** RN, PT, OT and ST keep their own
  `Episode` rows, but in episode 1 each row gets the same `episodeFrom` and
  `episodeTo`. A PT evaluation on day 4 does not start a new 60 days.
- **Saved episodes are corrected too**, by a script with a dry run (item 6).
- API field names and response shapes stay as they are.

### What to change

#### 1. One helper for all episode date maths

Put the rules in one small file with pure functions, for example
`src/episode/episode-dates.ts`, and use it everywhere:

```ts
export const EPISODE_DAYS = 60;
export const PERIOD_DAYS = 30;
export const RECERT_WINDOW_DAYS = 5;

// start = the SOC day at 00:00:00.000Z
episodeEnd(start)       // start + 59 days, 23:59:59.999Z
firstPeriodEnd(start)   // start + 29 days, 23:59:59.999Z
secondPeriodStart(start)// start + 30 days, 00:00:00.000Z
recertWindow(end)       // { from: end - 4 days at 00:00:00.000Z, to: end }
```

If the current code already has constants for these (the recert work added
`RECERT_WINDOW_LEAD_DAYS = 4`), reuse them. Do not keep two copies of a rule.

**Use UTC fields** (`setUTCDate`, `setUTCHours`, `Date.UTC`), not `setDate` and
`setHours`. Visit times are stored as the clinic's wall-clock time in UTC
fields: a 7:00 AM visit is `...T07:00:00Z`. The calendar date is therefore the
UTC date of the stored value. Local-time methods give a wrong day when the
server does not run in UTC, and around daylight saving changes.

#### 2. Episode end = start + 59 days

In the July copy, five places add **60** days, which makes a 61-day episode:

| File | Function |
|---|---|
| `src/patient-visit/patient-visit.service.ts` | `handleRnSocCompletion` |
| same | `resolveRecertWindowDecision` |
| same | `resolveEpisodeEnd` |
| same | `resolveEpisodeEndForVisit` |
| `src/workflow/workflow.engine.service.ts` | `resolveOrIncrementEpisode` |

Use `episodeEnd(start)` in each. Also correct the comments and Swagger examples
that say "+60 days".

In the recert and ROC functions, change **only the length**. See "Out of scope".

#### 3. Episode 1 starts on the SOC date, for every discipline

**What the July copy does:**

- `handleRnSocCompletion` sets the dates only when an **RN** completes the SOC,
  only on the row with `fk_employeetypeId = null`, and it uses the visit's
  **end** time (`visitDateTimeTo`).
- `resolveOrIncrementEpisode` (stage `EVAL`) then starts each discipline's
  episode on that discipline's **evaluation** date. It can also take over the
  `null` row and replace the SOC dates in it.

**What it must do:**

- When **any** discipline completes a SOC visit (RN, PT, OT or ST; SOC forms are
  `SOC_FORM_IDS`), set the dates on **all** episode 1 rows of that patient and
  chart. The start is the date of the visit's **start** time
  (`visiteDateTimeFrom`).
- Skip rows whose discipline is already discharged. Their `episodeTo` is the
  discharge date and must stay.
- When a discipline's episode 1 row is created or updated from an evaluation,
  use the SOC date, not the evaluation date.

Find the SOC date in this order:

1. The completed SOC visit of this patient and chart (`visiteDateTimeFrom`).
2. The planned SOC visit, if it is not completed, missed or cancelled.
3. `patient_Referral.pt_SOC_date`.
4. None of these: keep the current behaviour and log a warning with the patient
   id only.

`pt_SOC_date` comes third because in the July copy it holds the earliest visit
*planned* by the scheduler, which can move. Do not change how it is written.

#### 4. The 30-day periods

- `getPatientLupa`: `first30.dateTo` = SOC + 29 and `second30.dateFrom` =
  SOC + 30. The July copy already does this; move it to the helper.
  `second30.dateTo` is the episode end, so it is corrected by item 2.
- `getPatientScheduleCalendar`: `mid30DayDate` = SOC + 30, the **first day of the
  second 30** (day 31). Keep that meaning.
- A visit on day 30 counts in the first period only, and a visit on day 31 in the
  second period only.

#### 5. The recert window must follow the new end

The window is the last 5 days of the episode, both ends included.

**Watch this one.** `checkRecertWindow` in the July copy accepts
`daysToEpisodeEnd` from 0 to **5**. `episodeTo` is at 23:59:59.999, so that is
**6** days. With the corrected end it would open on day 55, one day early. Use
the helper's `recertWindow(end)`, or limit it to 0 to **4**.

Check every other user of the window as well: the dashboard summary
(`recertWindowFrom`, `recertWindowTo`), the recert save, and the re-check after a
visit is moved, added or missed.

#### 6. Correct the saved episodes

Write a script, for example `scripts/fix-episode-dates.ts`.

- **Dry run is the default.** It changes nothing and prints one line per row:
  `pt_episodeId`, `pt_id`, discipline id, old dates, new dates, reason. Print ids
  only, no patient names. End with totals per reason.
- `--apply` makes the changes in one transaction. First it saves the old dates of
  every row it will change to a file, so they can be put back.
- Running it a second time must change nothing.

Go through the rules in this order and use the first one that fits:

| Case | Action |
|---|---|
| The start or end date is empty | Skip |
| The discipline is discharged (completed discharge visit, or a saved Discharge decision) | Skip |
| Episode 1, the patient has no later episode, and the start is not the SOC date | Set start = SOC and end = SOC + 59 |
| Episode 1, the patient has a later episode, and the start is not the SOC date | List as "review", do not change |
| Any other episode (episode 2 and later too) that is exactly 61 days | Set end = start + 59 |
| Any other length that is not 60 days | List as "review", do not change; someone may have set it by hand |

Count days with both ends included, so a correct episode is 60. For this script,
use only the **completed** SOC visit as the SOC date. If there is none, keep the
start and check only the length.

Also:

- If recert decisions store their window (`RecertDecision`), recompute the window
  of open decisions on the changed rows.
- List separately the active patients whose recert window would now be in the
  past or already open, so the agency can check them.

**Do not run `--apply` on a shared, staging or production database.** The backend
developer reads the dry run and runs it.

### Out of scope

Do not change these in this part:

- When a recert creates the next episode, and that it starts the day after the
  old one ends (Part 2).
- ROC keeping the same episode instead of creating a new one (Part 2).
- LUPA thresholds (Part 5).
- `POST` and `PATCH` on `/episodes`, which store the dates they are given.
- `handleDischargeCompletion`, which sets `episodeTo` to the discharge date.

### What the EMR frontend reads

| Endpoint | Fields | Used for |
|---|---|---|
| `GET /episodes/patient/{pt_id}/chart-dropdown` | `episodeFrom`, `episodeTo`, `label`, `display_label`, `is_current` | Episode dropdown, calendar range |
| `GET /patient-visits/patient-schedule/{ptId}/{ptEpisodeId}` | `episodeFrom`, `episodeTo`, `mid30DayDate` | Schedule tab |
| `GET /patient-visits/lupa/{ptId}/{ptEpisodeId}` | `first30`, `second30` | LUPA line |
| `GET /patient-visits/clinician/dashboard-summary` | `recertWindowFrom`, `recertWindowTo`, `episodeTo` | Recert/DC Decisions |

- The frontend takes the date from the first 10 characters (`YYYY-MM-DD`). Keep
  sending `...T00:00:00.000Z` for starts and `...T23:59:59.999Z` for ends.
- It already colours days 1 to 30, 31 to 55 and 56 to 60 from `episodeFrom`. No
  frontend change is needed for this part.
- **Dropdown:** the disciplines' rows now have equal dates. If the endpoint would
  return the same chart and episode number more than once, return it once: the
  row with the latest `episodeTo`.

### Tests to add

Unit tests for the helper:

| SOC date | First 30 ends | Second 30 starts | Recert window | Episode ends | Covers |
|---|---|---|---|---|---|
| 2026-12-19 | 2027-01-17 | 2027-01-18 | 2027-02-12 to 2027-02-16 | 2027-02-16 | Year change |
| 2026-11-15 | 2026-12-14 | 2026-12-15 | 2027-01-09 to 2027-01-13 | 2027-01-13 | Client's example |
| 2026-10-20 | 2026-11-18 | 2026-11-19 | 2026-12-14 to 2026-12-18 | 2026-12-18 | US clock change |
| 2028-02-01 | 2028-03-01 | 2028-03-02 | 2028-03-27 to 2028-03-31 | 2028-03-31 | Leap year |

Run them with `TZ=UTC`, `TZ=America/Los_Angeles` and `TZ=Asia/Kolkata`. The
results must be the same.

Service tests:

1. RN completes the SOC on 2026-12-19 at 18:00. Every episode 1 row is 2026-12-19
   to 2027-02-16.
2. A PT evaluation on 2026-12-22 gives a PT row with the same dates, not
   2026-12-22.
3. A patient with no RN, whose PT does the SOC, also gets the SOC dates.
4. The recert prompt is off on day 55, on for days 56 to 60, and off on day 61.
5. LUPA counts a day 30 visit in `first30` and a day 31 visit in `second30`.
6. A discharged discipline keeps its discharge date as `episodeTo`.
7. The script's dry run changes nothing, and a second `--apply` changes nothing.

### Done when

- Every "What to change" item is either changed or confirmed as already correct.
- No other code calculates an episode end, a 30-day period or a recert window by
  hand.
- The build, the linter and all tests pass.

### Report back

For Part 1:

1. For items 1 to 6: already correct, changed, or not done, with the file names.
2. The test results in the three time zones.
3. The dry run totals, if you had a database to run it on.
4. Anything in the current code that contradicts this spec. Ask instead of
   guessing.

---

# Part 2. Task 2.2: Next episode after a recert

**Do Part 1 first.** This part uses its date
helper and its rule that all disciplines share the same episode dates.

### Goal

1. When the recert visit is **completed**, the next 60-day episode is created in
   the same chart. It starts the day after the current episode ends.
2. The chart dropdown returns it as **Chart 1, Episode 2**.
3. An **ROC keeps the same episode**. It never creates one.

Example, SOC on 12/19/2026:

| | Starts | Ends |
|---|---|---|
| Chart 1, Episode 1 | 12/19/2026 | 02/16/2027 |
| Recert visit completed | any day from 02/12 to 02/16/2027 | |
| Chart 1, Episode 2 | **02/17/2027** | 04/17/2027 |

These rules come from the client (call of 23 Dec 2026).

### Read this first

The code references below come from a **25 July 2026 copy** of the backend. The
real code is newer: the `RecertDecision` table and the one Recert OASIS per
episode were added on 23 Dec (see the Appendix). Use the
references to find the right place, not as facts about today's code.

Before you edit:

1. Search `src` for every `episode.create`, and for every query that takes the
   **latest** episode (`orderBy: { episode_id: 'desc' }` or
   `orderBy: { pt_episodeId: 'desc' }`).
2. For each item in "What to change", note whether it is already correct.
3. Change only what is still wrong, and report the rest as already correct.

### What the July copy does

| Place | What it does | Problem |
|---|---|---|
| `resolveRecertWindowDecision` (`patient-visit.service.ts`) | Creates the next episode when the clinician **answers "yes"**, starting **today** | Too early, wrong start |
| `resolveEpisodeEnd` and `resolveEpisodeEndForVisit` (same file) | Create the next episode when Recert **or ROC** is **chosen**, starting on that visit's date | Too early, wrong start, and an ROC must not create one |
| `resolveOrIncrementEpisode`, stage `ROC_RECERT` (`workflow.engine.service.ts`) | Creates the next episode when the plan of care is **saved**, starting on the visit date | Wrong moment, wrong start |
| `getChartDropdown` (`episode.service.ts`) | Label is `Ch #` + the **episode** number | Episode 2 reads as chart 2 |

### What to change

#### 1. One function that creates the next episode

Add one function, for example `ensureNextEpisode(recertVisit)`, and make it the
**only** code that creates episode 2 and later. The manual `POST /episodes`
stays as it is.

Call it when a visit changes to **completed** and its form is one of:

- a Recert OASIS (`RECERT_FORM_IDS`), or
- a combined ROC/Recert (forms 10 to 13), which counts as a recert.

In the July copy, visits are completed in the update function that calls
`handleRnSocCompletion` and `handleDischargeCompletion`. Check for other places
that set `isVisitCompleted`.

Steps:

1. Find the **current episode**: same patient, same chart, and the recert visit's
   date (`visiteDateTimeFrom`) is between `episodeFrom` and `episodeTo`. Do not
   take the latest episode.
2. New number = current `episode_id` + 1. Same `chart_id`.
3. Start = the day after the current `episodeTo`, at `00:00:00.000Z`. End =
   `episodeEnd(start)` from the Part 1 helper. The date the recert was done, or
   documented, does not change the start.
4. Create one row per discipline that continues (item 2).
5. Set `episodeId` to the new number on the continuing disciplines' visits in this
   chart that are dated inside the new episode and are not cancelled.

Do all steps in one transaction. Calling it twice, or two calls at the same time,
must not create a second row for the same patient, chart, episode number and
discipline.

A recert visit that is missed or cancelled creates nothing. Saving the Recert
decision or the plan of care creates nothing either.

#### 2. Which disciplines get a row

- Every discipline with a saved **Recert** decision for the current episode, and
  the discipline that did the recert visit.
- A discipline with a **Discharge** decision, or already discharged, gets none.
- A discipline that saves Recert **after** the recert visit was completed gets
  its row at that moment, with the same dates.
- Disciplines that make no decision (HHA, MSW, RD) get a row when a visit is
  first planned for them inside the new episode, with the same dates.

#### 3. Remove the old creation points

- `resolveRecertWindowDecision`, `resolveEpisodeEnd` and
  `resolveEpisodeEndForVisit` keep converting the visit but no longer create an
  episode.
- Keep the `newEpisode` key in their responses, with the value `null`. The
  frontend does not read it.
- In `resolveOrIncrementEpisode`, the `ROC_RECERT` stage no longer creates an
  episode.

#### 4. An ROC keeps the same episode

For a plain ROC (forms 6 to 9):

- No new `Episode` row, and no change to `episodeFrom` or `episodeTo`.
- The ROC visit, its form and the visits planned from its plan of care belong to
  the episode that covers **their own dates**.
- The recert window and the LUPA counts of that episode stay the same.

#### 5. Stop using "the latest episode" as "the current episode"

**This is the biggest risk in this task.** The next episode is created up to 5
days before it starts. In that time the latest row is a **future** episode, so
code that takes the latest one is wrong.

Example: the RN completes the recert on 02/12. On 02/14 the PT makes a normal
visit. With "latest", the PT's note is saved under Episode 2.

Add two shared functions and use them everywhere:

- `episodeForDate(patient, chart, discipline, date)`: the episode that covers the
  date. Use it for anything tied to a visit, with the **visit's** date.
- `currentEpisode(patient, chart)`: the episode that covers today (the clinic's
  day, as in `wallClockNow`). If none does, the one that started last. If none
  has started, the first one.

Places in the July copy that take the latest episode:

| Function | Use |
|---|---|
| `autoAssignFormsOnWay` | visit date |
| `createRocOrDischargeVisit` | visit date |
| `approveAssistantForm` (supervisory note) | visit date |
| `convertToMissedVisitForm` | visit date |
| `handleDischargeCompletion` (sets `episodeTo`) | visit date |
| `checkRecertWindow` | visit date |
| `getVisitDetailsScreen` | visit date |
| `checkAndNotifyLupa` | visit date |
| `assignDischargeSummaryNonVisit` | date of the visit that caused it, else current |
| `checkRequiresLastVisitScheduling` | current |
| `resolveOrIncrementEpisode`, stages `RECERT`, `ROC_RECERT` and `RESUMPTION_OF_CARE` | each new visit's own date |
| `getClinicianAssignedPatients` (`currentEpisode`) | current |

If a visit planned from a recert is dated after the current episode and the next
episode does not exist yet, leave its `episodeId` empty. Item 1, step 5 fills it.

Also check the queries that look at a discipline's visits without looking at the
episode, such as `isSecondLastEpisodeVisit` in
`checkRequiresLastVisitScheduling`. A flag from Episode 1 must not affect
Episode 2.

#### 6. Chart dropdown

`GET /episodes/patient/{pt_id}/chart-dropdown`:

- Return each chart and episode number **once**, although there is one row per
  discipline. Use the row with the latest `episodeTo`.
- Order by `chart_id`, then `episode_id`.
- `display_label` has the chart number **and** the episode number.
- `is_current` is `true` on exactly one item, chosen by `currentEpisode`. A next
  episode that has not started is **not** current.
- Build the dates in the labels from UTC fields.

Response on 02/14/2027, after the recert was completed on 02/12:

```json
[
  {
    "pt_episodeId": 501,
    "pt_id": 77,
    "chart_id": 1,
    "episode_id": 1,
    "display_label": "Ch #1 Ep #1:12/19/2026-02/16/2027",
    "is_current": true,
    "episodeFrom": "2026-12-19T00:00:00.000Z",
    "episodeTo": "2027-02-16T23:59:59.999Z"
  },
  {
    "pt_episodeId": 502,
    "pt_id": 77,
    "chart_id": 1,
    "episode_id": 2,
    "display_label": "Ch #1 Ep #2:02/17/2027-04/17/2027",
    "is_current": false,
    "episodeFrom": "2027-02-17T00:00:00.000Z",
    "episodeTo": "2027-04-17T23:59:59.999Z"
  }
]
```

Keep the `label` field, and correct its chart number.

#### 7. Correct the saved episodes

Write a script with the same safety rules as the Part 1 script: a dry run by
default, `--apply` to change data, old values saved first, ids only in the
output, and no change on a second run. Run it **after** the Part 1 script.

| Case | Action |
|---|---|
| A recert visit is completed and the next episode is missing | Create it (items 1 and 2) |
| The next episode comes from a completed recert but does not start the day after the previous one ends | Set the correct start and end |
| The next episode comes from an ROC | List as "review", do not change |
| The next episode exists but no recert visit is completed | List as "review", do not change |

ROC episodes need a person to look at them, because visits and forms may already
be saved under the extra number.

**Do not run `--apply` on a shared, staging or production database.** The backend
developer reads the dry run and runs it.

### Out of scope

- Choosing between ROC and ROC/Recert from the visit date, and counting an
  ROC/Recert as the episode's one Recert OASIS (Part 3).
- Discharge and Chart 2 when an ROC is missed (Part 4).
- LUPA thresholds (Part 5).
- Which discipline does the Recert OASIS. This is already built.

### What the frontend does

- Both episode dropdowns show `display_label`. If it is empty, they build
  `Ch #1 Ep #2:02/17/2027-04/17/2027` from the other fields.
- They open on the item with `is_current`. If there is none, they open on the
  episode that started last, never on a future one.
- The dashboard and the patient list read `currentEpisode` from the
  assigned patients endpoint (`getClinicianAssignedPatients`), so item 5 matters
  there.
- No field names change.

### Tests to add

| SOC date | Episode 1 ends | Episode 2 starts | Episode 2 ends | Covers |
|---|---|---|---|---|
| 2026-12-19 | 2027-02-16 | 2027-02-17 | 2027-04-17 | US clock change |
| 2026-11-15 | 2027-01-13 | 2027-01-14 | 2027-03-14 | Year change, ends on the clock change |
| 2026-10-20 | 2026-12-18 | 2026-12-19 | 2027-02-16 | US clock change in Episode 1 |
| 2028-02-01 | 2028-03-31 | 2028-04-01 | 2028-05-30 | Leap year |

Run them with `TZ=UTC`, `TZ=America/Los_Angeles` and `TZ=Asia/Kolkata`.

Service tests, for the SOC on 2026-12-19:

1. Saving Recert, or converting the visit, creates no episode.
2. Completing the recert on day 56 and completing it on day 60 give the same
   Episode 2: 2027-02-17 to 2027-04-17.
3. Completing it twice creates one row per discipline.
4. RN and PT recert, OT discharges: RN and PT get a row, OT does not.
5. The PT saves Recert after the RN completed the recert: the PT gets the same
   dates.
6. A missed recert visit creates nothing.
7. A completed ROC on day 40 creates nothing, and the episode dates do not
   change.
8. A completed ROC/Recert on day 58 creates Episode 2.
9. After the recert on day 56, a PT visit on day 58 has its form under Episode 1,
   and a visit on day 61 has its form under Episode 2.
10. The dropdown has one item per episode. `is_current` is Episode 1 on
    2027-02-16 and Episode 2 on 2027-02-17.
11. A recert in Episode 2 creates Episode 3, from 2027-04-18 to 2027-06-16.
12. The script's dry run changes nothing, and a second `--apply` changes nothing.

### Done when

- Only `ensureNextEpisode` creates episode 2 and later, apart from `POST /episodes`
  and the script.
- No code treats the latest episode as the current one.
- The build, the linter and all tests pass.

### Report back

For Part 2:

1. For items 1 to 7: already correct, changed, or not done, with the file names.
2. The test results in the three time zones.
3. The dry run totals, if you had a database to run it on.
4. Which start date visits from a recert's plan of care get. In the July copy it
   is the day after the save, which can still be inside the old episode. Report
   it; do not change it.
5. Anything in the current code that contradicts this spec. Ask instead of
   guessing.

---

# Part 3. Task 2.4: ROC inside the recert window

### Goal

The **visit date** decides the form of an ROC visit:

| ROC visit date | Form | Recert |
|---|---|---|
| Before the recert window | Plain ROC (6–9) | A separate Recert follows |
| In the last 5 days of the episode | ROC/Recert (10–13) | None. This visit is the Recert OASIS |
| After the episode end | None. See Part 4 | – |

The hospital discharge date and the order date do not matter.

Example, episode 11/15/2026 to 01/13/2027, window 01/09 to 01/13:

- ROC visit on 01/07: plain ROC, then a separate Recert.
- ROC visit on 01/09, 01/11 or 01/13: ROC/Recert.

### What the July copy does

- `workflow.constants.ts` has `ROC_FORM_IDS` (6–9), `ROC_RECERT_FORM_IDS` (10–13)
  and the stage `ROC_RECERT`.
- `patient-visit.service.ts` always uses `ROC_FORM_IDS` for a resumption of care
  (`resolveEpisodeEnd`, `resolveEpisodeEndForVisit`), so 10–13 are never picked.
- `RECERT_FORM_IDS` has only 47–50, so checks for "the Recert OASIS" miss 10–13.

### What to change

#### 1. One function that picks the form

```ts
// 'ROC' | 'ROC_RECERT' | 'AFTER_EPISODE'
rocKind(visitDate, episode)
```

- Pure function. Compare calendar days: `visitDate` against
  `recertWindow(episode.episodeTo)`, both ends included.
- `episode` is the one that was running when the patient went to hospital.
- Then map the kind and the discipline to the form id. LVN, PTA and COTA do not do
  an ROC; use the discipline's lead (RN, PT, OT).
- If that episode already has a **completed** Recert OASIS, return `'ROC'` (Q1).

#### 2. Use it everywhere the date is set

- An ROC visit is created or scheduled, also from Intake or the Scheduler.
- An ROC visit is moved to another day. Moving across the start of the window
  changes the visit type and form in both directions.
- The visit starts (`onWay`), as a last check before the form is given.

When the form changes, change the visit's type and its `Patient_Form` together, in
one transaction. If the form already has saved answers, do **not** replace it.
Return 409 with this message:
`"This visit's form is already started. Submit or clear it before changing the date."`

A date after the episode end is refused with 409:

```json
{
  "message": "The episode ends on 01/13/2027. A visit after that needs a new start of care.",
  "code": "ROC_AFTER_EPISODE_END"
}
```

#### 3. ROC/Recert is the episode's one Recert OASIS

Add one helper, for example `isRecertOasisForm(formId)`: true for 47–50 **and**
10–13. Use it in every place that asks "is there a Recert OASIS?".

- A planned or completed ROC/Recert means nobody else gets a Recert OASIS in that
  episode. `POST /patient-visits/{visitId}/recert` by another discipline returns
  `ALREADY_PLOTTED` with the ROC/Recert visit in `recertOasis`.
- **Never move it to another discipline.** The rule "the RN takes over the Recert
  OASIS from the PT" does not apply: this visit is also the patient's ROC.
- If a plain Recert OASIS was planned but not done, set that visit back to its old
  type when the ROC/Recert is planned. Use the code that already does this.
- If the ROC/Recert is moved before the window, missed or cancelled, it no longer
  counts. Run the existing re-check of the open Recert decisions.
- The discipline doing the ROC/Recert counts as "decided: Recert", so its row
  leaves Recert/DC Decisions. The other disciplines still decide.
- Completing it calls `ensureNextEpisode` (Part 2, item 1). Check that
  this works, do not write it twice.

### Out of scope

- When the next episode starts (Part 2).
- The form's questions.

### What the frontend does (done)

- Opens the form by the `formId` in `GET /patient-form/{id}`, never by the visit
  type name. Forms 10–13 open for RN, PT, OT and ST.
- Shows "ROC/Recert" on the patient's Schedule calendar when the type name contains
  "ROC" or "Resumption" and "Recert".
- Treats a visit type whose name contains "recert" as the Recert OASIS. Keep that
  word in the names of 10–13.

### Tests to add

Use the example episode above.

1. Visit on 01/08: plain ROC. On 01/09 and 01/13: ROC/Recert. On 01/14: 409.
2. Each discipline gets its own form: RN 10, PT 11, OT 12, ST 13.
3. Move from 01/07 to 01/10 and back: the type and form change both times.
4. Move with a started form: 409, nothing changed.
5. PT has an ROC/Recert, the RN saves Recert: `ALREADY_PLOTTED`, and the PT visit is
   not changed.
6. A planned RN Recert OASIS goes back to its old type when an ROC/Recert is planned.
7. An ROC/Recert that is missed: the Recert OASIS goes to the next discipline that
   chose Recert.
8. Completing an ROC/Recert creates exactly one next episode.

### Report back

- Where ROC visits are created today, and which of those places now use `rocKind`.
- What was already correct.

---

# Part 4. Task 2.5: Missed ROC, discharge and new chart

### Goal

The patient went to hospital and no ROC visit was done by the last day of the
episode. Then:

1. The patient is discharged.
2. One clinician gets a non-visit discharge **OASIS**: the first discipline on the
   case in the order RN, PT, OT, ST (the case manager).
3. Every other discipline gets a non-visit discharge **summary**.
4. New orders after that are a new SOC in a new chart.

Only the ROC **visit date** counts. Being out of hospital, or having orders, before
the episode end does not change this.

### What the July copy does

- `assignDischargeSummaryNonVisit` gives one summary (18–21), only to the discipline
  of a missed last visit, and links it to that visit.
- Nothing gives a non-visit discharge OASIS (14–17) or form 22.
- Nothing checks for an ROC that never happened.

### What to change

#### 1. A daily check

Run once a day after midnight, clinic time. Pick a patient when **all** are true:

- The patient is not discharged.
- The patient went to hospital in this episode: a completed Transfer OASIS, an open
  ROC visit or an ROC order, whichever the current code records.
- No ROC or ROC/Recert was completed after that.
- The last day of that episode is before today.
- There is no next episode. If a Recert was already completed, the ROC belongs to
  the next episode and nothing happens here.

If an ROC visit took place by the last day but its note is not finished, do not
discharge. The visit date counts, not the note.

**Protect the old data.** Only handle episodes that end on or after a start date
from config, for example `MISSED_ROC_DISCHARGE_FROM`. With no date set, the job does
nothing. Add a dry run that lists what it would do (patient id, chart, episode,
forms, clinicians) and changes nothing.

#### 2. Discharge the patient

In one transaction per patient:

- Set the status to `Discharged` through the code the normal discharge uses. The
  discharge date is `episodeTo`. The reason is "ROC visit not completed before the
  episode ended".
- Cancel the patient's open visits in that chart, the open ROC visit too.
- Create the forms (item 3).

Running it again must create nothing twice. One failing patient must not stop the
others.

#### 3. The non-visit forms

Take the disciplines that are active on the chart. Leave out the ones already
discharged. LVN, PTA and COTA count as their lead (RN, PT, OT).

| Who | Form |
|---|---|
| The first of RN, PT, OT, ST on the case | OASIS Discharge (Non-Visit): 14, 15, 16 or 17 |
| Every other discipline | Discharge Summary (Non-Visit): 18, 19, 20, 21 or 22 (MSW) |
| HHA, RD | None (Q2) |

- The clinician who gets the OASIS does not also get a summary.
- Assign it to the discipline's clinician. With no active clinician, still create
  the form and put it in the job's report.
- Move the creation code out of `assignDischargeSummaryNonVisit` into one shared
  function. The missed-visit flow must keep working as it does now.

Each form is a `Patient_Form` with:

| Field | Value |
|---|---|
| `visitId` | `null` |
| `chart_id`, `episode_id` | The chart and episode that ended |
| `status` | `ASSIGNED_TO_CLINICIAN` |
| Assignment | The clinician, with the usual filing deadline |

A form without a visit must not appear on calendars, visit counts, LUPA counts,
timesheets or mileage. Submitting it then follows the normal QA steps.

#### 4. Show the forms in Pending Documentation

`GET /patient-visits/clinician/dashboard-summary` must return them in
`pendingDocumentation`, and in `lateDocumentation` once the filing deadline is
over. Never in both. Include them in `counts`.

These rows must still appear although the patient is `Discharged`, until the form is
submitted.

```json
{
  "visitId": null,
  "patientFormId": 88123,
  "formDate": "2027-01-14T00:00:00Z",
  "patientId": 5012,
  "patientName": "…",
  "mrn": 5012,
  "patientImgUrl": null,
  "visitType": "OASIS RN Discharge (Non-Visit)",
  "visitDateTimeFrom": null,
  "visitDateTimeTo": null,
  "documentationDueAt": "2027-01-15T00:00:00Z",
  "completionPercentage": 0
}
```

- `patientFormId` is required. The row opens the form with it, and rows without a
  visit are told apart by it.
- `formDate` is **new**: the day the form was given, in clinic time. Send it on
  every row that has no visit.
- `visitType` is the form's name.
- The other fields stay as they are on normal rows.

Also:

- `GET /patient-form/patient/{patientId}` for that chart and episode returns these
  forms in `filled`, with `formDate`.
- `GET /patient-form/{id}` opens them with `visitId: null`, for the assigned
  clinician, also when the patient is discharged.

#### 5. New orders are a new SOC in a new chart

When new orders arrive for a patient discharged this way:

- They follow the normal Intake and Scheduler steps as a **new SOC**, never an ROC.
- The chart number goes up by one. The new chart starts with episode 1, and its
  dates come from the new SOC visit.
- The old chart, its episodes, visits and forms stay unchanged and readable.
- Everything that reads "the patient's visits" for an episode must also filter by
  chart, or old visits get into the new chart.

**Suggest the same clinicians.** For each discipline, send the clinician of the last
chart to the Scheduler as a suggestion: `suggestedClinician: { employeeId, name,
abbreviation }`, or `null`. Only suggest someone who is still active and in the same
discipline. The scheduler still chooses. Put it in the response the Scheduler
already loads for the patient, and tell us which one. The frontend does not show it
yet.

ROC orders that arrive **before** the episode ends stay an ROC in the same chart, if
the visit is on or before the last day.

### Out of scope

- A patient who stays home and is discharged normally.
- The questions in the non-visit forms.

### What the frontend does (done)

- Lists rows with `visitId` `null` or `0` in Today's Documentation and Late
  Documentation, with `formDate` as the form date.
- Shows them on that day in the popup's calendar, with "No visit" instead of a time.
- Opens the form from the row, and lists it on the patient chart under Outstanding
  Documentation.
- Has the sections for forms 14 to 22.

### Tests to add

1. RN, PT and OT on the case, open ROC visit, episode ended yesterday: RN gets 14, PT
   gets 19, OT gets 20. The patient is `Discharged` on `episodeTo`.
2. PT and ST only: PT gets 15, ST gets 21.
3. PT already discharged: no form for PT.
4. RN, HHA and MSW: RN gets 14, MSW gets 22, HHA gets nothing.
5. The job runs twice: no second form.
6. ROC visit on the last day: nothing happens. The same with an unfinished note.
7. The episode ends today: nothing happens until tomorrow.
8. A next episode exists: nothing happens.
9. The episode ended before the config date, or no date is set: nothing happens.
10. The forms are in the dashboard summary with `visitId: null` and `formDate`, and
    are counted once.
11. New orders after the discharge: chart 2, episode 1, and none of chart 1's visits
    in its schedule or LUPA counts.
12. The missed last visit flow still gives its discharge summary.

### Report back

- How the code knows that a patient is in hospital.
- The dry run result: how many patients and forms.
- Where `suggestedClinician` is returned.

---

# Part 5. Task 2.6: LUPA threshold per period

### Goal

Medicare pays a 30-day period in full only when it has enough visits, all
disciplines together. The number is different for each period and patient. Return
that number, or nothing when there is none. It is a warning for clinicians, never a
hard stop.

### What the July copy does

In `patient-visit.service.ts`:

- `getPatientLupa` returns the visit counts, with no threshold and no insurance.
- `totalVisits` also counts missed and cancelled visits.
- The counts filter by patient and date, not by chart.
- `checkAndNotifyLupa` uses a fixed `LUPA_THRESHOLD = 2`, the latest episode, and the
  text "Ch: 1". It also runs for patients without Medicare.

### What to change

Items 1, 2 and 3 can be done now. Items 4 and 5 need the documents named there.

#### 1. The response

`GET /patient-visits/lupa/{ptId}/{episodeId}`:

```json
{
  "episode": { "pt_episodeId": 912, "episodeFrom": "…", "episodeTo": "…" },
  "isMedicare": true,
  "thresholdStatus": "OK",
  "first30": {
    "dateFrom": "…", "dateTo": "…",
    "completedVisits": 3,
    "totalVisits": 6,
    "threshold": 5,
    "hhrg": "2AB21"
  },
  "second30": {
    "dateFrom": "…", "dateTo": "…",
    "completedVisits": 0,
    "totalVisits": 1,
    "threshold": 3,
    "hhrg": "3AB21"
  }
}
```

The numbers and codes are examples only.

- `threshold`: a whole number, or `null`.
- `hhrg`: the period's payment group code, or `null`.
- `isMedicare`: Medicare is the primary insurance on the period's dates.
- `thresholdStatus`, for finding problems:

| Value | Meaning |
|---|---|
| `OK` | Both periods have a threshold |
| `NOT_MEDICARE` | Medicare is not primary. Both thresholds are `null` |
| `OASIS_NOT_FINISHED` | The OASIS that sets the group is not finished |
| `MISSING_DATA` | A value for the group is missing |
| `NO_TABLE` | No thresholds loaded for that year |

If the periods differ, give the reason of the first period without a threshold. A
period that has one still returns it.

**Never send a default number.** When the threshold is not known, send `null`. Until
items 4 and 5 are done, `threshold` is always `null`.

#### 2. The counts

- `completedVisits`: completed visits in the period.
- `totalVisits`: completed visits plus the ones still to be done. Leave out missed
  and cancelled visits, and forms without a visit.
- Filter by patient **and chart**.
- All disciplines count, HHA and MSW too (supervisory-only visits: Q4).
- Use the Part 1 period helpers for the dates.

#### 3. Medicare as primary insurance

One function, for example `isMedicarePrimary(patientId, date)`, from the patient's
primary insurance on that date. In the July copy this is `IntakeInsurancePrimary`
(`category`, `type`, `effectiveFrom`, `effectiveTo`). The newer Eligibility data may
be better; use what billing uses.

Traditional Medicare counts. A Medicare Advantage plan or Medicaid does not. If the
data cannot tell Medicare Advantage from traditional Medicare, say so in the report.

#### 4. Thresholds in a table by year

New table, for example `LupaThreshold`:

| Column | Type |
|---|---|
| `id` | Int, primary key |
| `year` | Int |
| `hhrg` | String |
| `threshold` | Int |

Unique on (`year`, `hhrg`).

- Fill it with an import script that reads the CMS file for a year. CMS sets new
  values every year, and has published a final rule for 2027.
- The developer downloads the file from cms.gov. **The AI agent must not type
  thresholds from memory or make them up.**
- The script checks every row: a known code and a whole number of 2 or more. It
  prints how many rows it read and the lowest and highest threshold. A bad row stops
  the import and nothing is saved.
- A new year is new rows, not a code change.
- Choose the year in one function, `thresholdYear(periodEnd)`: the year the 30-day
  period **ends**. A period that crosses January 1 uses the second year. Example:
  12/15/2026 to 01/13/2027 uses the 2027 thresholds.
- If that year is not loaded yet, return `NO_TABLE`. Do not use the year before.

#### 5. The payment group (HHRG) of each period

Each 30-day period has its own group. The client named what decides it:

| Input | Where it comes from |
|---|---|
| Came from an institution or the community | Referral and hospital stay dates. Institution = a stay that ended in the **30 days** before the period starts. Keep 30 in one constant |
| Primary diagnosis | The coded diagnosis |
| Comorbidity adjustment | Secondary diagnoses |
| Functional status | OASIS answers |
| Home health in the last 60 days | Earlier periods |

**Wait for the document.** Jackie is sending the document with the exact rules and
values. Do not build the calculation from memory. Before that, prepare only:

- A function `periodHhrg(patient, chart, episode, period)` that returns a code or the
  reason there is none.
- The list of inputs above that are missing in the database.

If the document gives another number than the 30 days above, stop and ask.

Also check whether the CMS grouper software, or a group already saved by the Coder or
billing, can be used instead of writing the rules again. If a group is already
stored, use it, so EMR and billing never show different ones.

When it is built: the first period uses the SOC, Recert or ROC/Recert OASIS of the
episode. "Finished" means the status the coding team uses for a final OASIS. Work
the group out again when the OASIS or the diagnoses change.

#### 6. The LUPA notification

`checkAndNotifyLupa`:

- Use the period's real threshold. With `null`, send nothing.
- Compare with `totalVisits`, so an early visit with enough visits planned after it
  sends no alert. Send nothing for a period with no visits.
- Use `episodeForDate` with the visit's date, not the latest episode.
- Put the real chart number in the text instead of `1`.
- Send one alert per clinician, period and episode until the count is fine again.
- Keep the type `LUPA_RISK` and its data keys.

### Out of scope

- Payment amounts and claims.
- Blocking a visit or a frequency because of a LUPA.

### What the frontend does (done)

Reads `isMedicare`, and `completedVisits`, `totalVisits` and `threshold` of each
period. When a threshold is `null` or missing, or `isMedicare` is `false`, it shows
the count alone, as today, and never warns.

| Place | With a threshold |
|---|---|
| Patient Schedule tab | "1st 30: 3 of 5": `completedVisits` of `threshold`. Red when `totalVisits` is below the threshold, green when it is reached, black when `totalVisits` is 0 |
| Manage Frequency, Physician Order Edit Frequencies, Add a New Discipline | "Heads up, this creates a LUPA" while the planned visits are too few. Asks "Change your frequency?" when closing; the clinician can keep it |
| Patient Calendar | The same warning, gone when a moved visit makes the count fine |

The frontend counts the planned visits itself, with the rules of item 2. A period
with no visits is not a LUPA, and a period that is over gives no warning.

### Tests to add

1. Not Medicare: `isMedicare: false`, thresholds `null`, `NOT_MEDICARE`.
2. OASIS not finished: thresholds `null`, `OASIS_NOT_FINISHED`, counts still correct.
3. With a test table and group: the threshold of the right year and code. The two
   periods can differ.
4. A period from 12/15/2026 to 01/13/2027 uses the 2027 threshold. With only 2026
   loaded: `null`, `NO_TABLE`.
5. No rows for the year: `null`, `NO_TABLE`. Never `2`.
6. `totalVisits` leaves out missed and cancelled visits and forms without a visit.
7. Visits of an older chart are not counted.
8. A visit on day 30 is in the first period, on day 31 in the second.
9. Notification: none without a threshold, none with enough visits planned, one when
   too few, and not repeated.
10. The import refuses a file with a bad row.

### Report back

- How Medicare as primary insurance is found, and whether Medicare Advantage can be
  told apart.
- Which group inputs are missing in the database.
- Whether a grouper or a stored group can be used.

---

# Appendix. Recert decisions as built on 23 Dec 2026

Already in `Symmetry-Application-BE`, branch `vinod-dev`. **Do not rebuild it.**

## The flow

1. Each discipline on the case (RN, PT, OT, ST) decides Recert or Discharge on the
   EMR dashboard. One can discharge while the others recert.
2. There is one Recert OASIS per patient per episode. The first discipline that
   chose Recert does it, in the order RN, PT, OT, ST.
3. That discipline's last visit in the last 5 days of the episode becomes the
   Recert OASIS.
4. With no visit in that window, Recert is not saved. The clinician moves a visit
   into the window or writes a physician order.

## Saving a Recert

`POST /patient-visits/{visitId}/recert`, body `{ "skilledNeed": "..." }`.
The frontend already reads this response:

```json
{
  "message": "Saved",
  "recertOasis": {
    "visitId": 488512,
    "discipline": "RN",
    "date": "2027-02-04T09:00:00",
    "converted": true
  },
  "recertStatus": "CONVERTED"
}
```

| Case | `recertOasis` | `converted` | `recertStatus` |
|---|---|---|---|
| This save changed a visit to Recert OASIS | the visit | `true` | `CONVERTED` |
| A Recert OASIS already exists (this or another discipline) | that visit | `false` | `ALREADY_PLOTTED` |
| A higher discipline recerts but has no visit in the window yet | `{ "discipline": "RN" }` (no visitId/date) | `false` | `LEAD_DISCIPLINE_PENDING` |
| The lead discipline (this one) has no visit in the window | **Do not save.** Return **409** with `{ "message": "...", "recertStatus": "NO_VISIT_IN_WINDOW" }` | – | `NO_VISIT_IN_WINDOW` |

## Status

B1 to B7 are the item numbers of the 23 Dec request. "The contract above" is the
response under "Saving a Recert".

| Task | Done | Notes |
|---|---|---|
| B1 | Yes | Recert rows for the next **14 days** (`RECERT_LIST_DAYS`); reassessment and supervisory rows stay at 7. A row leaves the list once **its discipline** decided (Recert or Discharge) for that episode. |
| B2 | Yes | New table `RecertDecision`: one row per patient + chart + episode + discipline (`RN`/`PT`/`OT`/`ST`; LVN counts as RN), with decision, reason, discharge date, recert window, who and when. Discharge per discipline: **`visitId` in the discharge body**, `POST /patient-visits/patient/{patientId}/discharge` `{ "date": "YYYY-MM-DD", "visitId": 123 }` (the row's visit). The frontend now sends it. The patient is Discharged only when the last discipline discharges (as before). |
| B3 | Yes | Lead = first `RECERT` in RN, PT, OT, ST order. One Recert OASIS per episode: a Recert OASIS that is already there (same or higher discipline, or already done) is never duplicated. **Implemented the proposal:** when the RN recerts after the PT had it, the RN's last visit becomes it and the PT visit goes back to its old type (*not confirmed by the client yet*). When the lead discharges, the next discipline that chose Recert gets it. |
| B4 | Yes | `POST /patient-visits/{visitId}/recert` returns `message`, `recertOasis` and `recertStatus` exactly as in the contract above, and 409 `NO_VISIT_IN_WINDOW` (nothing saved). The visit type becomes the discipline's `OASIS RN/PT/OT/ST Recert`; its old type is kept to set it back. An assistant visit that becomes the Recert OASIS goes to its supervising clinician. |
| B5 | Yes | After a visit is moved, created (`POST /patient-visits`, Physician Order `add-with-visits`), missed or cancelled, the patient's open Recert decisions are re-checked: the lead's last visit in the window becomes the Recert OASIS, and one that left the window goes back. |
| B6 | Yes | `GET /patient-form/manager/case-conference` rows: `decision` = `"Recert"` / `"Discharge"`, and `recertDecisions` = `{ chartId, episodeNo, summary, leadDiscipline, recertOasis, disciplines: [{ discipline, decision, reason, dischargeDate, windowFrom, windowTo, decidedByEmployeeId, decidedByName, decidedAt }] }`. Only patients with a Case Conference form are listed there. |
| B7 | Yes | The row's recert window now comes from **its own discipline's** episode covering the visit (episodes are stored per discipline); before, any episode of the patient could be picked. Calendar fields unchanged (`typeOfVisitName`, `employeeType.abbreviation`, `isVisitMissed`, `isVisitCompleted`). |

Not confirmed by the client yet: the OT and ST order, moving the Recert OASIS to
the RN, and who recerts when only HHA or MSW are left.
