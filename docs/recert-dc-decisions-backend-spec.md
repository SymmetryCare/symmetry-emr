# Recert/DC decisions in the Clinical Manager (backend spec)

**Task 2.3** of the EMR task list. Written 25 Dec 2026 by the EMR frontend team.
Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.

## Goal

When a clinician saves Recert or Discharge on the EMR dashboard, the Clinical
Manager sees it in **Case Conference > Recert/DC**, with the reason. The client
asked for this **on Save** (call of 22 Dec 2026).

Most of the backend was built on 23 Dec. See `recert-backend-handover.md`, items
B1 to B7. What is left:

1. Put the `RecertDecision` migration on the server.
2. List a saved decision even when the patient has **no Case Conference form**.
3. Test the whole flow with a real patient.

## Read this first

- `recert-backend-handover.md` describes the decisions as built. Do not rebuild
  them. If the code differs from that file, report it.
- Some references below come from a **25 July 2026 copy** of the backend, which is
  older than the decision work. Use them to find the right place, not as facts
  about today's code.
- If tasks 2.1 and 2.2 are merged, use their `episodeForDate` and `currentEpisode`
  functions. This spec does not need them.

## 1. Put the migration on the server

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

## 2. List decisions that have no Case Conference form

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

### The row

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

## 3. Rules to keep as they are

These are built. The client has not confirmed them yet, so do not change them:

- The Recert OASIS order is RN, PT, OT, ST.
- If the RN recerts after the PT has the Recert OASIS, it moves to the RN.
- HHA, MSW and RD never do a Recert OASIS.

## Out of scope

- Creating the next episode after the recert (task 2.2).
- ROC inside the recert window (task 2.4).
- Who may open the Case Conference list. Keep the current Clinical Manager check.

## What the frontend does

- The **Decision** column shows `Recert` in green and `Discharge` in red, each with
  its disciplines, for example "Recert RN, PT" and "Discharge OT".
- The reasons open on hover, and stay open on click or tap.
- Without `recertDecisions`, it shows the plain `decision` value. Without either,
  it shows "Not decided".
- Empty (`null`) fields are safe in the updated frontend. The **older** one shows
  an empty list when a row has `null` in a field such as `date_of_submission` or
  `clinician`. Release the updated frontend before item 2.

## Tests to add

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

## Test with a real patient (frontend and backend together)

Use a **test patient** on the test server, after items 1 and 2 are there. Do not
use a real patient's chart, because these steps change visits.

| Step | Expected |
|---|---|
| **A. Visit in the window.** The RN has a visit in the last 5 days of the episode. The RN saves Recert with a reason | The visit becomes the Recert OASIS. The row leaves the RN's list. The Clinical Manager sees "Recert RN" and the reason |
| **B. No visit in the window.** The RN saves Recert | Nothing is saved and the row stays. The RN is asked to move a visit or write a physician order. The Clinical Manager sees nothing new |
| B, continued. The RN moves a visit into the window from that prompt | Recert is saved, and the moved visit becomes the Recert OASIS |
| **C. Mixed.** The RN saves Recert, then the OT saves Discharge with a date | The patient stays admitted. Only the OT's visits are affected. The Clinical Manager sees "Recert RN" and "Discharge OT" with the date |
| C, continued. The PT also saves Recert | No second Recert OASIS. The PT's visits do not change. The Clinical Manager sees "Recert RN, PT" |

## Report back

1. Item 1: does the migration match the model and apply cleanly on an empty local
   database?
2. Item 2: done, or already correct, with the file names.
3. The test results.
4. Anything in the current code that contradicts this spec or the handover file.
   Ask instead of guessing.
