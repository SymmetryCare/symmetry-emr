# Episode dates and 30-day periods (backend spec)

**Task 2.1** of the EMR task list. Written 25 Dec 2026 by the EMR frontend team.
Repo: `Symmetry-Application-BE` (NestJS + Prisma).

## Goal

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

## Read this first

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

## Decisions already made

- **All disciplines share the SOC dates.** RN, PT, OT and ST keep their own
  `Episode` rows, but in episode 1 each row gets the same `episodeFrom` and
  `episodeTo`. A PT evaluation on day 4 does not start a new 60 days.
- **Saved episodes are corrected too**, by a script with a dry run (item 6).
- API field names and response shapes stay as they are.

## What to change

### 1. One helper for all episode date maths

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

### 2. Episode end = start + 59 days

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

### 3. Episode 1 starts on the SOC date, for every discipline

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

### 4. The 30-day periods

- `getPatientLupa`: `first30.dateTo` = SOC + 29 and `second30.dateFrom` =
  SOC + 30. The July copy already does this; move it to the helper.
  `second30.dateTo` is the episode end, so it is corrected by item 2.
- `getPatientScheduleCalendar`: `mid30DayDate` = SOC + 30, the **first day of the
  second 30** (day 31). Keep that meaning.
- A visit on day 30 counts in the first period only, and a visit on day 31 in the
  second period only.

### 5. The recert window must follow the new end

The window is the last 5 days of the episode, both ends included.

**Watch this one.** `checkRecertWindow` in the July copy accepts
`daysToEpisodeEnd` from 0 to **5**. `episodeTo` is at 23:59:59.999, so that is
**6** days. With the corrected end it would open on day 55, one day early. Use
the helper's `recertWindow(end)`, or limit it to 0 to **4**.

Check every other user of the window as well: the dashboard summary
(`recertWindowFrom`, `recertWindowTo`), the recert save, and the re-check after a
visit is moved, added or missed.

### 6. Correct the saved episodes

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

## Out of scope

These are separate tasks. Do not change them here:

- When a recert creates the next episode, and that it starts the day after the
  old one ends (task 2.2).
- ROC keeping the same episode instead of creating a new one (task 2.4).
- LUPA thresholds (task 2.6).
- `POST` and `PATCH` on `/episodes`, which store the dates they are given.
- `handleDischargeCompletion`, which sets `episodeTo` to the discharge date.

## What the EMR frontend reads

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

## Tests to add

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

## Done when

- Every "What to change" item is either changed or confirmed as already correct.
- No other code calculates an episode end, a 30-day period or a recert window by
  hand.
- The build, the linter and all tests pass.

## Report back

Send this to the frontend team:

1. For items 1 to 6: already correct, changed, or not done, with the file names.
2. The test results in the three time zones.
3. The dry run totals, if you had a database to run it on.
4. Anything in the current code that contradicts this spec. Ask instead of
   guessing.
