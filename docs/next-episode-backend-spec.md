# Next episode after a recert (backend spec)

**Task 2.2** of the EMR task list. Written 25 Dec 2026 by the EMR frontend team.
Repo: `Symmetry-Application-BE` (NestJS + Prisma).

**Do task 2.1 first** (`episode-dates-backend-spec.md`). This spec uses its date
helper and its rule that all disciplines share the same episode dates.

## Goal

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

## Read this first

The code references below come from a **25 July 2026 copy** of the backend. The
real code is newer: the `RecertDecision` table and the one Recert OASIS per
episode were added on 23 Dec (see `recert-backend-handover.md`). Use the
references to find the right place, not as facts about today's code.

Before you edit:

1. Search `src` for every `episode.create`, and for every query that takes the
   **latest** episode (`orderBy: { episode_id: 'desc' }` or
   `orderBy: { pt_episodeId: 'desc' }`).
2. For each item in "What to change", note whether it is already correct.
3. Change only what is still wrong, and report the rest as already correct.

## What the July copy does

| Place | What it does | Problem |
|---|---|---|
| `resolveRecertWindowDecision` (`patient-visit.service.ts`) | Creates the next episode when the clinician **answers "yes"**, starting **today** | Too early, wrong start |
| `resolveEpisodeEnd` and `resolveEpisodeEndForVisit` (same file) | Create the next episode when Recert **or ROC** is **chosen**, starting on that visit's date | Too early, wrong start, and an ROC must not create one |
| `resolveOrIncrementEpisode`, stage `ROC_RECERT` (`workflow.engine.service.ts`) | Creates the next episode when the plan of care is **saved**, starting on the visit date | Wrong moment, wrong start |
| `getChartDropdown` (`episode.service.ts`) | Label is `Ch #` + the **episode** number | Episode 2 reads as chart 2 |

## What to change

### 1. One function that creates the next episode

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
   `episodeEnd(start)` from the 2.1 helper. The date the recert was done, or
   documented, does not change the start.
4. Create one row per discipline that continues (item 2).
5. Set `episodeId` to the new number on the continuing disciplines' visits in this
   chart that are dated inside the new episode and are not cancelled.

Do all steps in one transaction. Calling it twice, or two calls at the same time,
must not create a second row for the same patient, chart, episode number and
discipline.

A recert visit that is missed or cancelled creates nothing. Saving the Recert
decision or the plan of care creates nothing either.

### 2. Which disciplines get a row

- Every discipline with a saved **Recert** decision for the current episode, and
  the discipline that did the recert visit.
- A discipline with a **Discharge** decision, or already discharged, gets none.
- A discipline that saves Recert **after** the recert visit was completed gets
  its row at that moment, with the same dates.
- Disciplines that make no decision (HHA, MSW, RD) get a row when a visit is
  first planned for them inside the new episode, with the same dates.

### 3. Remove the old creation points

- `resolveRecertWindowDecision`, `resolveEpisodeEnd` and
  `resolveEpisodeEndForVisit` keep converting the visit but no longer create an
  episode.
- Keep the `newEpisode` key in their responses, with the value `null`. The
  frontend does not read it.
- In `resolveOrIncrementEpisode`, the `ROC_RECERT` stage no longer creates an
  episode.

### 4. An ROC keeps the same episode

For a plain ROC (forms 6 to 9):

- No new `Episode` row, and no change to `episodeFrom` or `episodeTo`.
- The ROC visit, its form and the visits planned from its plan of care belong to
  the episode that covers **their own dates**.
- The recert window and the LUPA counts of that episode stay the same.

### 5. Stop using "the latest episode" as "the current episode"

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

### 6. Chart dropdown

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

### 7. Correct the saved episodes

Write a script with the same safety rules as the 2.1 script: a dry run by
default, `--apply` to change data, old values saved first, ids only in the
output, and no change on a second run. Run it **after** the 2.1 script.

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

## Out of scope

- Choosing between ROC and ROC/Recert from the visit date, and counting an
  ROC/Recert as the episode's one Recert OASIS (task 2.4).
- Discharge and Chart 2 when an ROC is missed (task 2.5).
- LUPA thresholds (task 2.6).
- Which discipline does the Recert OASIS. This is already built.

## What the frontend does

- Both episode dropdowns show `display_label`. If it is empty, they build
  `Ch #1 Ep #2:02/17/2027-04/17/2027` from the other fields.
- They open on the item with `is_current`. If there is none, they open on the
  episode that started last, never on a future one.
- The dashboard and the patient list read `currentEpisode` from the
  assigned patients endpoint (`getClinicianAssignedPatients`), so item 5 matters
  there.
- No field names change.

## Tests to add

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

## Done when

- Only `ensureNextEpisode` creates episode 2 and later, apart from `POST /episodes`
  and the script.
- No code treats the latest episode as the current one.
- The build, the linter and all tests pass.

## Report back

1. For items 1 to 7: already correct, changed, or not done, with the file names.
2. The test results in the three time zones.
3. The dry run totals, if you had a database to run it on.
4. Which start date visits from a recert's plan of care get. In the July copy it
   is the day after the save, which can still be inside the old episode. Report
   it; do not change it.
5. Anything in the current code that contradicts this spec. Ask instead of
   guessing.
