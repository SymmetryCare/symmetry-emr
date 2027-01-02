# Last visit follows the Recert/DC decision (backend spec)

> **Replaced on 2 Jan 2027** by `discharge-and-recert-visit-types-backend-spec.md`, which
> covers tasks 18 and 19 together. Send that file, not this one.

**Task 19** of the 28 Dec 2026 task list (old no. 2.3). Written 29 Dec 2026 by the
EMR frontend team, for the backend developer and their AI agent.
Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.

## Goal

1. The last visit of each discipline's frequency starts as a **discharge** visit.
2. When the clinician chooses **Recert**, that visit becomes one of these:
   - the **Recert OASIS**, if this discipline does it (order RN, PT, OT, ST)
   - a **reassessment**, if the therapist's 30 days are due
   - a **regular visit**, in every other case
3. The type is worked out again whenever the schedule or a decision changes.
4. The save response tells the EMR which visits changed.

These rules come from the client (call of 28 Dec 2026).

**Example.** RN, PT and OT are on the case. The episode ends 02/05/2027, so the
recert window is 02/01 to 02/05.

| Step | RN last visit (02/04) | PT last visit (02/03) | OT last visit (02/02) |
|---|---|---|---|
| Frequencies are saved | Discharge | Discharge | Discharge |
| PT saves Recert | Discharge | **Recert OASIS** | Discharge |
| RN saves Recert | **Recert OASIS** | **Reassessment** (30 days due) | Discharge |
| OT saves Recert | Recert OASIS | Reassessment | **Regular** (30 days not due) |

## How to work

1. The code references come from a **25 July 2026 copy** of the backend. The real
   code is newer: the `RecertDecision` table, the one Recert OASIS per episode and
   its re-check were added on 23 Dec (`recert-backend-handover.md`). Use the
   references to find the right place, not as facts.
2. Check today's code first. Change only what is still wrong, and report the rest
   as already correct.
3. If the code contradicts this file, ask instead of guessing.
4. Do not rebuild the 23 Dec work. Extend it.
5. Keep the existing API field names and response shapes. This file only **adds**
   one field, `visitChanges`.
6. Find forms and visit types by **form id**, not by name.
7. Dates are the clinic's wall-clock time in UTC fields. Use UTC methods, never
   `setDate` / `setHours`.
8. Task 2.1 (episode dates) should be done first, because the recert window depends
   on the episode end.

**The backend developer does these steps, not the AI agent:** run migrations on a
server, and run the script in item 7 with `--apply` after reading its dry run.

## Form ids

| Visit | RN | PT | OT | ST |
|---|---|---|---|---|
| Regular visit | 36 | 37 | 38 | 39 |
| Reassessment | none | 41 | 42 | 40 |
| Discharge visit note | 43 | 44 | 45 | 46 |
| Recert OASIS | 47 | 48 | 49 | 50 |
| OASIS Discharge | 55 | 56 | 57 | 58 |

The visit type is the form's `visit_type_id`. Nursing has no reassessment form, so
an RN visit becomes a regular visit.

LVN counts as RN, PTA as PT, and COTA/OTA as OT. **MSW, HHA and RD are not part of
this task**: leave their visits as they are (question Q2).

## What the July copy does

| Place | What it does | Problem |
|---|---|---|
| `createAllRegularVisitsFromPoc` (`workflow.engine.service.ts`) | Creates every visit as a regular visit. A comment says the last one stays regular until the clinician decides | The last one must start as a discharge |
| `resolveEpisodeEnd`, `resolveEpisodeEndForVisit` (`patient-visit.service.ts`) | Changes the last visit to Discharge, Recert or ROC when the clinician answers a popup | Older flow. The rule must live in one place |
| The 23 Dec recert work (not in the copy) | Turns the lead's last visit in the window into the Recert OASIS, and sets it back to its old type when it loses it | The other disciplines' visits never change. "Old type" may now be a discharge, which is wrong for a discipline that chose Recert |

## What to change

### 1. One function that decides the types

Write one **pure** function, with no database calls, for example
`planLastVisitTypes(input)`. It gets the episode, its visits and its decisions, and
returns the visits to change. A second function, for example
`syncLastVisitTypes(ptId, chartId, episodeNo)`, loads the data, calls the first one
and saves the result.

**Which visit is "the last visit".** Per discipline group and episode, it is the open
visit with the latest start. If two start at the same time, take the higher `visitId`.

- Open means: not completed, not missed, not cancelled, and not held for a
  physician's signature.
- Skip supervisory and PRN visits when looking for it.
- If the last visit found is an SOC, ROC or Evaluation, change nothing for that
  discipline.

**Its type:**

| Decision of the discipline | Type of its last visit |
|---|---|
| None yet | Discharge visit note (43–46) |
| Discharge | Discharge visit note, or OASIS Discharge (see item 2) |
| Recert, and it is the lead | Recert OASIS, on its last visit **in the recert window** |
| Recert, and it is the lead, but it has no visit in the window (for example it was moved out later) | Reassessment if due, else regular |
| Recert, and it is not the lead | Reassessment if due, else regular |

- The **lead** is the first discipline that chose Recert, in the order RN, PT, OT,
  ST. Keep the 23 Dec code for this.
- If a Recert OASIS is already **completed** in this episode, nobody else gets one.
  The other recerting disciplines get a reassessment or a regular visit.
- A visit that is **no longer** the last one (visits were added after it, or it was
  moved earlier) goes back to a reassessment or a regular visit.
- **Work the type out every time.** Do not put the saved old type back. When the RN
  takes the Recert OASIS from the PT, the PT visit becomes a reassessment or a
  regular visit, because the PT also chose Recert.

**When a reassessment is due (PT, OT, ST).** If today's code already has a 30-day rule
for the Reassessments list, use that same rule. If not:

- Take the discipline's latest assessment before this visit, completed or still
  scheduled: SOC, ROC, Evaluation, Reassessment or Recert OASIS.
- It is due when this visit is **30 days or more** after that assessment.

### 2. Discharge visit or OASIS Discharge

Task 18 covers who does the OASIS Discharge. For this task, keep one small function
that answers "which discharge form", and call it from item 1:

- As long as any discipline has no decision, or chose Recert, use the **discharge
  visit note** (43–46).
- When every RN, PT, OT and ST on the case chose Discharge, keep today's rule for who
  gets the OASIS Discharge. Task 18 changes only this function.

**This part will break if it is not fixed.** In the July copy
`countOtherActiveDisciplines` treats a discipline as finished when it has an open
discharge visit. From now on **every** discipline has one by default. So the first
discipline to discharge would wrongly look like the last one: it would get the OASIS
Discharge and the patient would be marked **Discharged** too early.

A discipline is finished only when it **chose Discharge** (`RecertDecision`), or its
discharge visit is **completed**.

### 3. When to run it

Run `syncLastVisitTypes` after each of these, in the same transaction. Lock per
patient, so two saves at once cannot create two Recert OASIS visits.

| Event | Where in the July copy |
|---|---|
| Visits created from a frequency | `createAllRegularVisitsFromPoc` |
| Visits created another way | `POST /patient-visits`, `discipline.service.ts` `create`, Physician Order `add-with-visits`, and when a held order is signed |
| A visit is moved, missed, cancelled or deleted | `update`, `markVisitMissed`, `remove` |
| Recert or Discharge is saved | `POST /patient-visits/{id}/recert`, `POST /patient-visits/patient/{id}/discharge` |
| The next episode gets its visits | Same rule for that episode |

The 23 Dec re-check already runs on several of these. Replace it with this function.
Do not run two re-checks. For visits created from a frequency, run it once at the
end, not once per visit.

### 4. Changing a visit safely

- **Never change** a visit that is completed, missed or cancelled, or that the
  clinician has started (`onWay`).
- **Never lose answers.** If the visit's form already has saved answers, do not change
  the visit. Write it to the log.
- If the visit has a form with **no answers**, change the form with the visit, the way
  the 23 Dec work does for the Recert OASIS. A visit must never have two forms.
- Create the `Discipline` row for the new visit type if it is missing, as
  `resolveEpisodeEnd` does. Without it the form is not assigned at Start Visit.
- An **assistant** (LVN, PTA, COTA) cannot do a discharge, reassessment or Recert
  OASIS. Give the visit to the supervising clinician, as the 23 Dec work does. Leave
  it with them if it later becomes a regular visit.
- Running the function twice must change nothing the second time.

### 5. Code that breaks when the last visit is a discharge

Search `src` for every place that reads the visit type, `DISCHARGE_VISIT_FORM_IDS` or
the word `discharge`. Up to now a discharge visit meant "the clinician decided". That
is no longer true. Check at least these:

| Place | Problem | Fix |
|---|---|---|
| `countOtherActiveDisciplines` | See item 2 | Use the decision |
| `createPatientVisitSafe` | It finds an existing visit by patient, discipline, **visit type** and time. When a frequency is saved again, the last visit is now a discharge, so it is not found and a **duplicate** is created | Do not compare the visit type for this check |
| `determineFormToAssign` | For a regular visit it uses the discipline's latest form. After a discharge form there is no next step, so it may return **no form** | For a regular visit, return the discipline's regular form (36–39) |
| `setTreatmentPause` | It treats a discharge visit as "already decided" and skips the ROC or the question | Use the decision |
| `checkRequiresLastVisitScheduling`, `isSecondLastEpisodeVisit` | They count on the last visit being regular | Check they still work |
| `POST /patient-visits/{id}/recert` | Must accept a row whose visit is a discharge | Do not require a recert type |

### 6. API changes

**a) New field `visitChanges`** in the responses of
`POST /patient-visits/{visitId}/recert` and
`POST /patient-visits/patient/{patientId}/discharge`:

```json
{
  "message": "Saved",
  "recertOasis": { "visitId": 501, "discipline": "RN", "date": "2027-02-04T09:00:00", "converted": true },
  "recertStatus": "CONVERTED",
  "visitChanges": [
    {
      "visitId": 501,
      "discipline": "RN",
      "date": "2027-02-04T09:00:00",
      "oldVisitType": "Skilled Nursing Discharge Visit Note",
      "newVisitType": "OASIS RN Recert"
    },
    {
      "visitId": 502,
      "discipline": "PT",
      "date": "2027-02-03T09:00:00",
      "oldVisitType": "OASIS PT Recert",
      "newVisitType": "Physical Therapy Reassessment"
    }
  ]
}
```

- List **every** visit this save changed, for all disciplines.
- Always send the array. Send `[]` when nothing changed.
- `discipline` is `RN`, `PT`, `OT` or `ST`. `date` is the visit's start, in the same
  format as `recertOasis.date`. The type names are the ones the calendar shows.
- Everything else in both responses stays the same, including the 409
  `NO_VISIT_IN_WINDOW`. On a 409 nothing is saved and no visit changes.

**b) The Recert/DC Decisions list** (`GET /patient-visits/clinician/dashboard-summary`,
`recerts`). **Do not pick these rows by a recert visit type.** Before the decision the
last visit is now a discharge, so the list would become empty.

- List a discipline when it has no decision for the episode, its recert window starts
  within 14 days (`RECERT_LIST_DAYS`), and it still has an open visit in the episode.
- The row's visit is the discipline's last visit. Send its real `visitType`.
- Reassessment and supervisory rows stay as they are.

### 7. Existing visits

Write a script for visits that are already scheduled. It runs `syncLastVisitTypes` for
every admitted patient's current episode, and for the next episode if it exists.

- The default is a **dry run**. It changes nothing and prints the visit id, episode,
  discipline, date, old type, new type and reason. No patient names.
- It also prints the visits it skipped and why (started, has answers).
- `--apply` saves the changes. Only the backend developer uses it.
- Past, completed, missed and cancelled visits are never changed.

## Out of scope

- Who gets the OASIS Discharge when everyone discharges, and switching it when a date
  moves (task 18). Item 2 only prepares for it.
- The clinician changing the form during a visit.
- Creating the next episode (task 2.2).
- The order RN, PT, OT, ST. It is confirmed.

## Questions for the client

Work with the "until answered" column. Keep each rule in one place, so an answer
changes one line.

| # | Question | Until answered |
|---|---|---|
| Q1 | The last visit is day 28 since the last reassessment, and the next visit will be after day 30. Reassess now? | No. Only from day 30 |
| Q2 | Should the last MSW, HHA and RD visits also start as a discharge? They have no Recert/DC decision today | No, leave them |
| Q3 | The clinician completes the last visit as a discharge without choosing Recert or DC. Is that discipline discharged? | Yes. Save it as a Discharge decision |

## What the EMR frontend does (done, 29 Dec)

- After **Recert** is saved, the "Marked As Recert" popup lists the visits from
  `visitChanges`, for example "PT visit on 02/03/2027 is now Physical Therapy
  Reassessment." The clinician's own Recert OASIS visit is named in the sentence above
  the list.
- After **Discharge** is saved, the "Discharge Scheduled" popup lists them too.
- Today's Visits, the calendar and the dashboard load again after the save, so they
  show the new type.
- The Recert/DC Decisions tab now accepts rows whose visit type contains "recert"
  **or** "discharge". Before, it dropped discharge rows. **Deploy this EMR version
  before or together with the backend.**
- Without `visitChanges` the EMR works as it does today.

Files: `visit_type_change.dart`, `recreate_reassessment_popup.dart`,
`upcoming_dashboard_visits.dart`. Tests: `test/visit_type_change_test.dart`,
`test/recert_window_test.dart`.

## Tests to add

Rules (the pure function):

1. No decision: the last visit of RN, PT, OT and ST is a discharge. The others are regular.
2. PT recerts alone, with a visit in the window: that visit is the Recert OASIS.
3. RN recerts after PT: the RN visit is the Recert OASIS. The PT visit is a
   reassessment at 30 days and a regular visit at 29 days. It is never a discharge.
4. OT recerts when the RN has the Recert OASIS: the OT visit is a reassessment or a
   regular visit.
5. LVN visits count as RN visits, PTA as PT, and COTA as OT.
6. The lead changes to Discharge: the next recerting discipline gets the Recert OASIS.
7. A visit is added after the last one: the new one is a discharge, the old one is regular.
8. The last visit is moved before another one: the types swap.
9. The last visit is missed or cancelled: the visit before it becomes the last one.
10. Two visits at the same time: only one changes.
11. The last visit is started, or its form has answers: nothing changes.
12. MSW, HHA and RD visits, and supervisory and PRN visits, never change.
13. Running it twice changes nothing the second time.

Service and API:

14. RN discharges while PT has no decision: the RN gets the **discharge visit note**,
    and the patient is **not** marked Discharged.
15. Saving the same frequency twice creates no duplicate last visit.
16. A discharge visit that became regular opens the regular visit note at Start Visit.
17. `visitChanges` lists all changed visits, and is `[]` when none changed.
18. 409 `NO_VISIT_IN_WINDOW`: no decision is saved and no visit changes.
19. The Recert/DC Decisions list shows an undecided patient whose last visit is a
    discharge, and drops the row after the decision.
20. Two disciplines save Recert at the same time: only one Recert OASIS exists.
21. The script's dry run writes nothing.

## Done when

- A new frequency plots its last visit as a discharge.
- The example table at the top gives the same types on a test patient.
- An episode never has two Recert OASIS visits.
- The Recert/DC Decisions list has the same patients as before.
- All tests pass, and the dry run was read by the backend developer.

## Report back

1. For each item 1 to 7: changed, or already correct, with the file names.
2. Every place from item 5 you found, and what you did with it.
3. The 30-day rule you used, and where it is.
4. The dry run: how many visits change, per old and new type, and how many are skipped.
5. A real response with `visitChanges` for Recert and for Discharge (test patient).
6. Anything that contradicts this file.
