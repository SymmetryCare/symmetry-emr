# EMR backend spec: tasks 2.1, 2.2 and 2.3

Written 25 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma). Work from the branch
that has the recert decision work of 23 Dec (`vinod-dev`).

| Part | Task | What it does |
|---|---|---|
| 1 | 2.1 | An episode is 60 days from the SOC date, for every discipline |
| 2 | 2.2 | A completed recert creates the next episode; an ROC never does |
| 3 | 2.3 | The Clinical Manager sees every saved Recert or Discharge decision |
| Appendix | | What was built on 23 Dec. For reference; do not rebuild it |

## How to work

1. Do Part 1, then Part 2. Part 2 uses the date helper from Part 1. Part 3 can be
   done at any time.
2. Make one commit or pull request per part, so each can be reviewed alone.
3. "Item 2" always means item 2 **of the same part**.
4. The code references come from an older copy of the backend. Check today's code
   first, change only what is still wrong, and report the rest as already correct.
5. If the code contradicts this file, ask instead of guessing.
6. Keep API field names and response shapes, except where a part says otherwise.

**The backend developer does these steps, not the AI agent:**

- Run the data scripts with `--apply` (Part 1, item 6 and Part 2, item 7), after
  reading the dry run.
- Run `prisma migrate deploy` on a server (Part 3, item 1), after a backup.

At the end, send the frontend team one report that answers the "Report back" list
of each part.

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
- ROC keeping the same episode instead of creating a new one (task 2.4).
- LUPA thresholds (task 2.6).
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
  frontend change is needed for this spec.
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
  ROC/Recert as the episode's one Recert OASIS (task 2.4).
- Discharge and Chart 2 when an ROC is missed (task 2.5).
- LUPA thresholds (task 2.6).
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

# Part 3. Task 2.3: Recert/DC decisions in the Clinical Manager

### Goal

When a clinician saves Recert or Discharge on the EMR dashboard, the Clinical
Manager sees it in **Case Conference > Recert/DC**, with the reason. The client
asked for this **on Save** (call of 22 Dec 2026).

Most of the backend was built on 23 Dec. See the
Appendix. What is left:

1. Put the `RecertDecision` migration on the server.
2. List a saved decision even when the patient has **no Case Conference form**.
3. Test the whole flow with a real patient.

### Read this first

- The Appendix describes the decisions as built. Do not rebuild them. If the
  code differs from it, report it.
- Some references below come from a **25 July 2026 copy** of the backend, which is
  older than the decision work. Use them to find the right place, not as facts
  about today's code.
- If Part 2 is done, use its `episodeForDate` and `currentEpisode` functions. This
  part does not need them.

### 1. Put the migration on the server

Migration: `20261223150000_recert_decisions` (table `RecertDecision`).

**The backend developer runs this, not the AI agent.** Take a database backup
first.

Show what is waiting:

```bash
npx prisma migrate status
```

Apply it:

```bash
npx prisma migrate deploy
```

- `migrate deploy` applies **every** waiting migration, not only this one. Read
  the list from `migrate status` before running it.
- Apply it before, or together with, the code that reads the table. Without the
  table, saving a decision, the dashboard summary and the Case Conference list
  can fail.
- Never use `migrate dev` or `migrate reset` on a server. They can delete data.

What the agent does here: check that the migration file matches the
`RecertDecision` model in `schema.prisma`, and that it applies cleanly to an empty
local database. Report the result.

### 2. List decisions that have no Case Conference form

**Today:** `GET /patient-form/manager/case-conference` starts from Case Conference
forms (`form_id = 72`). The `recert-dc` tab keeps only the forms whose category is
`Recert/DC`. So a saved decision does not appear when:

- the patient has no Case Conference form, or
- their form has another category, such as `Wound care`.

**Change**, for `tab=recert-dc`:

- Return one row for every patient, chart and episode that has a saved decision,
  with or without a form.
- If a `Recert/DC` form exists for the same patient, chart and episode, return the
  form's row with the decisions in it. Do not add a second row.
- Keep returning `Recert/DC` forms that have no decision. The frontend shows "Not
  decided" for them.
- Each row shows the decisions of **its own** chart and episode, not the
  patient's latest ones.

The `wound-care` and `visit-utilization` tabs do not change. The request without a
`tab` (All Patients) returns the rows without a form too.

**Paging, sorting and filters** must cover both kinds of row together:

- `total` counts both, and no row is missing or repeated between pages.
- Sort by newest first: `created_at` for a form, the latest `decidedAt` for a row
  without a form.
- `patientId` works on both. `dateFrom` and `dateTo` use the same date as the
  sort. `employeeId` matches the assigned clinician, or for a row without a form
  the person who decided.

Do not create a Case Conference form automatically. That would add paperwork that
nobody asked for.

#### The row

A row without a form has the same fields. The form fields are `null`:

```json
{
  "patient_form_id": null,
  "form_id": null,
  "formName": "Case Conference",
  "status": null,
  "created_at": "2027-02-10T18:00:00.000Z",
  "updated_at": "2027-02-10T18:00:00.000Z",
  "date_of_submission": null,
  "category": "Recert/DC",
  "decision": "Recert",
  "frequency": null,
  "patient": { "pt_id": 77, "name": "Test Patient", "chart_no": "1" },
  "clinician": { "staff_id": 12, "name": "Test Nurse", "abbreviation": "RN" },
  "status_history": [],
  "recertDecisions": {
    "chartId": 1,
    "episodeNo": 1,
    "leadDiscipline": "RN",
    "recertOasis": {
      "visitId": 488512,
      "discipline": "RN",
      "date": "2027-02-12T09:00:00.000Z"
    },
    "disciplines": [
      {
        "discipline": "RN",
        "decision": "RECERT",
        "reason": "Wound care and teaching for a new catheter.",
        "dischargeDate": null,
        "windowFrom": "2027-02-12",
        "windowTo": "2027-02-16",
        "decidedByEmployeeId": 12,
        "decidedByName": "Test Nurse",
        "decidedAt": "2027-02-10T18:00:00.000Z"
      },
      {
        "discipline": "OT",
        "decision": "DISCHARGE",
        "reason": null,
        "dischargeDate": "2027-02-14",
        "windowFrom": "2027-02-12",
        "windowTo": "2027-02-16",
        "decidedByEmployeeId": 15,
        "decidedByName": "Test Therapist",
        "decidedAt": "2027-02-11T16:30:00.000Z"
      }
    ]
  }
}
```

`patient` and `clinician` are shortened here. Send the same fields as for a form
row. For a row without a form, `clinician` is the person who made the latest
decision.

- `disciplines` is in the order RN, PT, OT, ST.
- `recertDecisions` is `null` when nothing is decided.
- `recertDecisions` already has a `summary` field, left out of the example. Keep
  sending it.
- `decidedAt` is a **real UTC time**. The frontend converts it to the viewer's
  time zone.
- `dischargeDate`, the window dates and the visit date are **calendar dates**. The
  frontend reads the first 10 characters and never converts them.

### 3. Rules to keep as they are

These are built. The client has not confirmed them yet, so do not change them:

- The Recert OASIS order is RN, PT, OT, ST.
- If the RN recerts after the PT has the Recert OASIS, it moves to the RN.
- HHA, MSW and RD never do a Recert OASIS.

### Out of scope

- Creating the next episode after the recert (Part 2).
- ROC inside the recert window (task 2.4).
- Who may open the Case Conference list. Keep the current Clinical Manager check.

### What the frontend does

- The **Decision** column shows `Recert` in green and `Discharge` in red, each with
  its disciplines, for example "Recert RN, PT" and "Discharge OT".
- The reasons open on hover, and stay open on click or tap.
- Without `recertDecisions`, it shows the plain `decision` value. Without either,
  it shows "Not decided".
- Empty (`null`) fields are safe in the updated frontend. The **older** one shows
  an empty list when a row has `null` in a field such as `date_of_submission` or
  `clinician`. The frontend team must release the updated one before item 2
  goes live, so tell them when item 2 is ready.

### Tests to add

1. A saved Recert for a patient with no form returns one row with the reason.
2. A saved decision and a `Recert/DC` form in the same episode return one row.
3. A decision for a patient whose only form is `Wound care` appears in
   `recert-dc`. The form stays in `wound-care`.
4. A `Recert/DC` form without a decision still appears, with
   `recertDecisions: null`.
5. RN and PT recert, OT discharges: one row with three entries, in the right
   order.
6. A patient with decisions in episodes 1 and 2 has two rows, each with its own
   decisions.
7. With 25 mixed rows and `limit=20`, page 1 has 20 rows, page 2 has 5, `total` is
   25, and nothing is repeated.
8. A user who is not a Clinical Manager still gets 403.

### Test with a real patient (frontend and backend together)

Use a **test patient** on the test server, after items 1 and 2 are there. Do not
use a real patient's chart, because these steps change visits.

| Step | Expected |
|---|---|
| **A. Visit in the window.** The RN has a visit in the last 5 days of the episode. The RN saves Recert with a reason | The visit becomes the Recert OASIS. The row leaves the RN's list. The Clinical Manager sees "Recert RN" and the reason |
| **B. No visit in the window.** The RN saves Recert | Nothing is saved and the row stays. The RN is asked to move a visit or write a physician order. The Clinical Manager sees nothing new |
| B, continued. The RN moves a visit into the window from that prompt | Recert is saved, and the moved visit becomes the Recert OASIS |
| **C. Mixed.** The RN saves Recert, then the OT saves Discharge with a date | The patient stays admitted. Only the OT's visits are affected. The Clinical Manager sees "Recert RN" and "Discharge OT" with the date |
| C, continued. The PT also saves Recert | No second Recert OASIS. The PT's visits do not change. The Clinical Manager sees "Recert RN, PT" |

### Report back

For Part 3:

1. Item 1: does the migration match the model and apply cleanly on an empty local
   database?
2. Item 2: done, or already correct, with the file names.
3. The test results.
4. Anything in the current code that contradicts this spec or the Appendix.
   Ask instead of guessing.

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
