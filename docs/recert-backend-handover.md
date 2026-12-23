# Recert/DC Decisions: backend handover

From the client calls with Jackie on 22 Dec 2026 (EMR dashboard, section 1.1).
Written 23 Dec 2026 by the EMR frontend team. Branch: `vinod-dev`.

## The flow Jackie wants

1. Each discipline on the case (RN, PT, OT, ST) decides **Recert** or **Discharge**
   on the EMR dashboard (Recert/DC Decisions tab). One can discharge while the
   others recert.
2. If more than one discipline chooses Recert, only **one** does the Recert
   OASIS. Order: **RN, then PT, then OT, then ST**.
3. Only **one Recert OASIS per patient per episode**, no matter how many
   clinicians are on the case.
4. The recert window is the **last 5 days of the episode**. The chosen
   discipline's **last visit in the window** becomes the Recert OASIS. If only
   one visit is in the window, that one.
5. If the Recert OASIS is already plotted (for example the RN did it first),
   the PT gets no prompt and no PT visit changes.
6. If there is no visit in the window, the clinician moves one into the window
   (Review Schedule) or submits a Physician Order for more visits. A visit
   moved or added into the window must then become the Recert OASIS.
7. On Save, the Clinical Manager module (Case Conference tab, Recert/DC
   Decision) shows "Recert" and the reason (skilled need).

Jackie is still writing the **visit type rules**. They will confirm the order
(she once said "OT, ST" and once "ST, OT") and who may do a Recert OASIS.

## What the frontend already does

| Part | Frontend today | Needs backend |
|---|---|---|
| 2-week list | Summary rows (days 1–7) + calendar recert visits (days 8–14) | B1 |
| Recert window | Server's `recertWindowFrom/To`, else last 5 days of episode | B7 |
| Who does the Recert OASIS | Checks the patient calendar for a recert-type visit of a higher discipline in the window. Cannot see other disciplines' decisions | B2, B3, B4 |
| Last visit in window | Picks it and tells the clinician. **Cannot change the visit type** | B4 |
| No visit in window | Checks the schedule **before** saving. With no visit in the window, Recert is **not saved** and the patient stays on the list. Prompt: Review Schedule / Physician Order. "No Visit to Move" popup when nothing is in the 7 days before the window. After a visit is moved into the window, Recert is saved with the skilled need typed before | B4 (409) |
| Physician Order | Opens a new order with a "Recertification visit needed" S-BAR note | B5 |
| Discharge | One call per **patient** | B2 |
| Clinical Manager | Nothing | B6 |

The frontend is ready for B4: once `POST /patient-visits/{visitId}/recert`
returns `recertOasis`, the frontend shows the backend's answer and stops
guessing from the calendar (`RecertOasisInfo.fromResponse` in
`recert_window.dart`).

---

## B1. Dashboard summary: Recert/DC Decisions for 14 days

**Today:** `GET /patient-visits/clinician/dashboard-summary` returns recerts
for the next **7** days (`RECERT_WINDOW_DAYS`). Jackie wants **2 weeks**.

**Change:**
- Return Recert/DC Decision rows for the next **14 days**.
- Keep leaving out rows that are already decided, **per discipline** (see B2).

Once this is live, the frontend removes its calendar workaround. Today a
recert decided in days 8–14 still shows, because the calendar has no
"decided" flag.

## B2. One Recert/Discharge decision per discipline

**Today:**
- Recert is saved per visit: `POST /patient-visits/{visitId}/recert`,
  body `{ "skilledNeed": "..." }`.
- Discharge is per **patient**: `POST /patient-visits/patient/{patientId}/discharge`,
  body `{ "date": "YYYY-MM-DD" }`. This discharges the whole patient, but
  Jackie wants one discipline to be able to discharge while the others recert.

**Change:**
- Store one decision per **patient + episode + discipline**: `RECERT` or
  `DISCHARGE`, with the reason (skilled need), who decided, and when.
- Discharge for one discipline only. Either:
  - add `"discipline": "PT"` (or the visit id) to the discharge body, or
  - add `POST /patient-visits/{visitId}/discharge` with `{ "date": "YYYY-MM-DD" }`.

  Tell us which one you pick and we'll switch the frontend.
- The patient is fully discharged only when every discipline chose Discharge.
- Dashboard summary rows: hide the row only for the discipline that decided.
  Other disciplines still see theirs.

Suggested table:

```
episode_recert_decision
  id, patient_id, episode_id, discipline (RN|PT|OT|ST|...),
  decision (RECERT|DISCHARGE), reason, discharge_date,
  decided_by_employee_id, decided_at
  unique (episode_id, discipline)
```

## B3. Who does the Recert OASIS, and only one per episode

**Rule:** of the disciplines with decision `RECERT`, the first in **RN, PT,
OT, ST** order does the Recert OASIS. Assistants never do one: LVN visits
count as RN, PTA as PT, COTA as OT. HHA, MSW and RD never do one.

**Change:**
- Enforce **one Recert OASIS per patient per episode** on the server, for
  example a unique check on `(episode_id, visit_type = RECERT_OASIS)`.
- Recompute who does it when a decision changes:
  - A higher discipline chooses Recert after a lower one already has the
    Recert OASIS (PT has it, then RN recerts). **Proposed:** move it to the RN
    and set the PT visit back to its old type. *Needs Jackie's confirmation.*
  - The lead discipline switches to Discharge. Hand the Recert OASIS to the
    next discipline that chose Recert.

## B4. On Recert save: change the visit type and say what happened

When `POST /patient-visits/{visitId}/recert` saves:

1. Work out the lead discipline (B3).
2. If the episode already has a Recert OASIS, change nothing.
3. Else take the lead discipline's **last visit in the recert window** that is
   not missed and not completed, and change its visit type to **Recert OASIS**.
4. Return the result in the response.

**Response contract** (the frontend already reads this; `snake_case` and a
`data` wrapper also work):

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

What the frontend shows for each:

- **Other discipline** → "RN already has the Recert OASIS on 02/04/2027, so none
  of your visits change." Without a date: "RN does the Recert OASIS…".
- **Own discipline, `converted: true`** → "Your RN visit on 02/04/2027 is now
  the Recert OASIS."
- **409** → the message is shown in the Mark As Recert popup. The frontend
  normally never sends this case: it checks the schedule first and does not
  save (user's decision, 23 Dec 2026: the patient must stay on the list until
  a visit is in the window). The backend check is the safety net, for example
  when the schedule changed in between.

`discipline` must be the group: `RN`, `PT`, `OT` or `ST`.

## B5. Convert later, when a visit lands in the window

The Recert OASIS must also be set after the save, whenever the lead
discipline gets a visit in the window:

- **Visit moved** into the window (Review Schedule uses the existing move
  visit API from the patient calendar).
- **New visits created** in the window from a Physician Order (the recert
  prompt opens one with a "Recertification visit needed:" S-BAR note).
- **Visit moved out** of the window, missed, or cancelled. Move the Recert
  OASIS to the next last visit in the window, if there is one.

Run the B4 steps 1–3 on these events, but only for disciplines that already
saved Recert. Never create a second Recert OASIS.

Note: today the frontend saves Recert itself right after a visit is moved
into the window from the recert prompt. It does not save when visits are
added by a Physician Order; the clinician saves Recert again once those
visits exist.

## B6. Clinical Manager module: Case Conference

**Jackie (22 Dec):** on Save, the Clinical Manager module → Case Conference
tab → **Recert/DC Decision** shows **"Recert"** and the reason. The reason
opens on hover or click. This prepares the clinical manager for case
conference.

**Change:** add the B2 decisions to the Case Conference data. Per patient and
episode, return each discipline's:

- decision
- reason (skilled need)
- discharge date
- who decided, and when
- the Recert OASIS visit (from B4)

The Clinical Manager frontend will show it once the field names are agreed.

## B7. Data checks

- **Recert window on summary rows.** `recertWindowFrom` / `recertWindowTo`
  should be the last 5 days of the **current** episode (`RECERT_WINDOW_LEAD_DAYS`
  = 4, both ends included). Seen on ProHealth (22 Dec): Eric Gonzalez's row has
  End of Episode 12/22/2026 but window 02/16/2027 – 02/20/2027. The episode and
  the window don't match.
- **Visit type name.** The frontend finds recert visits by the visit type name
  (contains "recert", not "supervisory" / "reassessment"). Keep "Recert" in the
  Recert OASIS type name, for example `RN Recert OASIS`.
- **Patient calendar.** `GET /patient-visits/calendar-by-patient/{from}/{to}/{patientId}`
  must keep returning `visitTypeName`, `discipline`, `isVisitMissed` and
  `isVisitCompleted` for every clinician's visits. The frontend check uses them.

## Open questions for Jackie

- The order after PT: **OT, ST** or **ST, OT**? (Frontend uses RN, PT, OT, ST.)
- If PT already has the Recert OASIS and the RN then chooses Recert, does it
  move to the RN?
- If only HHA / MSW are left recerting, who does the Recert OASIS?

## Frontend files

- `lib/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart`:
  window, discipline order, `planRecert`, `RecertOasisInfo`.
- `.../widgets/recreate_reassessment_popup.dart` (`_showRecert`, `_recertPlan`):
  the prompts.
- `.../widgets/widgets/recert_reassessment_popup.dart` (`markVisitAsRecert`,
  `dischargePatientOnDate`): the save calls.
- `test/recert_window_test.dart`: the rules as tests.

---

## Backend status (23 Dec 2026, `Symmetry-Application-BE` branch `vinod-dev`)

| Task | Done | Notes |
|---|---|---|
| B1 | Yes | Recert rows for the next **14 days** (`RECERT_LIST_DAYS`); reassessment and supervisory rows stay at 7. A row leaves the list once **its discipline** decided (Recert or Discharge) for that episode. |
| B2 | Yes | New table `RecertDecision`: one row per patient + chart + episode + discipline (`RN`/`PT`/`OT`/`ST`; LVN counts as RN), with decision, reason, discharge date, recert window, who and when. Discharge per discipline: **`visitId` in the discharge body**, `POST /patient-visits/patient/{patientId}/discharge` `{ "date": "YYYY-MM-DD", "visitId": 123 }` (the row's visit). The frontend now sends it. The patient is Discharged only when the last discipline discharges (as before). |
| B3 | Yes | Lead = first `RECERT` in RN, PT, OT, ST order. One Recert OASIS per episode: a Recert OASIS that is already there (same or higher discipline, or already done) is never duplicated. **Implemented the proposal:** when the RN recerts after the PT had it, the RN's last visit becomes it and the PT visit goes back to its old type (*still to confirm with Jackie*). When the lead discharges, the next discipline that chose Recert gets it. |
| B4 | Yes | `POST /patient-visits/{visitId}/recert` returns `message`, `recertOasis` and `recertStatus` exactly as in the contract above, and 409 `NO_VISIT_IN_WINDOW` (nothing saved). The visit type becomes the discipline's `OASIS RN/PT/OT/ST Recert`; its old type is kept to set it back. An assistant visit that becomes the Recert OASIS goes to its supervising clinician. |
| B5 | Yes | After a visit is moved, created (`POST /patient-visits`, Physician Order `add-with-visits`), missed or cancelled, the patient's open Recert decisions are re-checked: the lead's last visit in the window becomes the Recert OASIS, and one that left the window goes back. |
| B6 | Yes | `GET /patient-form/manager/case-conference` rows: `decision` = `"Recert"` / `"Discharge"`, and `recertDecisions` = `{ chartId, episodeNo, summary, leadDiscipline, recertOasis, disciplines: [{ discipline, decision, reason, dischargeDate, windowFrom, windowTo, decidedByEmployeeId, decidedByName, decidedAt }] }`. Only patients with a Case Conference form are listed there. |
| B7 | Yes | The row's recert window now comes from **its own discipline's** episode covering the visit (episodes are stored per discipline); before, any episode of the patient could be picked. Calendar fields unchanged (`typeOfVisitName`, `employeeType.abbreviation`, `isVisitMissed`, `isVisitCompleted`). |

Deploy: `npx prisma migrate deploy` (migration `20261223150000_recert_decisions`).

Still open with Jackie: OT/ST order, B3 move to the RN, who recerts when only HHA/MSW are left.
