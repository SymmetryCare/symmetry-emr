# Hold visits until the Physician Order is signed (backend spec)

Written 30 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.
Task 3.3 in the client task list.

## Goal

Some visits added by a Physician Order must wait until the physician signs it. Each
agency decides which ones, with two On/Off settings:

| Setting | Field | ProHealth |
|---|---|---|
| Hold a new discipline's first visit | `holdNewDisciplineFirstVisit` | **On** |
| Hold frequency visits | `holdFrequencyVisits` | **Off** |

ProHealth's frequency visits go ahead at once, even with no verbal order, because the
patient is already being seen. (Client calls, 23 and 28 Dec 2026.)

A waiting visit is on the patient's calendar but has no clinician, and nobody is asked
to take it. When the order is signed, the visit is released and assigned as usual.

## How to work

**Part of this is probably built already.** The frontend already uses these, so look
for them first:

- `GET` and `PUT /order-hold-settings`
- `heldForOrderFormId` on the rows of `GET /patient-visits/calendar-by-patient/...`
- `visits[].waitingForSignature` in the answer of
  `POST /discipline/patient/:ptId/add-with-visits`

We only have a copy of your code from 25 July 2026, and it has none of them. So:

1. **Read the current code first**, including other branches and unfinished work for
   task 3.3. Do not build a second version of anything.
2. Before changing code, compare it with each numbered section below and list: done,
   different, or missing. Then change only what is different or missing.
3. If the current code contradicts this file, stop and ask the backend developer.
4. Use the project's existing patterns for permissions, transactions, errors and tests.
5. Do not run migrations, scripts or data changes on a shared, staging or production
   database. The backend developer does that.

## What to change

### 1. The two settings

`GET /order-hold-settings`: any signed-in user.

```json
{ "holdFrequencyVisits": false, "holdNewDisciplineFirstVisit": true, "saved": true }
```

`PUT /order-hold-settings`: admins only. The body has both fields and the answer has
the same format as `GET`.

```json
{ "holdFrequencyVisits": false, "holdNewDisciplineFirstVisit": true }
```

- Save **one row per agency**. Take the agency from the signed-in user, never from the
  request.
- If nothing is saved, both are `false`. `saved` says whether an admin has saved them.
- Both fields must be true or false. Otherwise return 400.
- A user who is not an admin gets 403 with the message
  `Only an admin can change the order hold settings.` The screen shows this message.
- Log who changed a setting, when, and the old and new values.

**Set ProHealth** to `holdNewDisciplineFirstVisit: true`, `holdFrequencyVisits: false`.
Use a script or data migration that finds the agency safely and can run twice. Do not
write a company id from a test database into it. The backend developer runs it. An admin
can also set it in Establishment → Clinical → Visits.

### 2. Which visits wait

Decide this for each visit, on the server, when an order adds it.

| What the order does | Waits when |
|---|---|
| Adds a new discipline: its first visit | `holdNewDisciplineFirstVisit` is On |
| Adds a new discipline: its later visits in the same order | Its first visit waits, or `holdFrequencyVisits` is On |
| Adds visits for a discipline that already sees the patient | `holdFrequencyVisits` is On |
| Removes or changes visits (Edit Frequencies) | **Never.** Applied on Submit |
| Adds wound care | Always. Keep the current rule |
| Adds supplies | **Never** (changed 28 Dec) |
| Changes medications | Never |

- **A verbal order counts as signed.** If the order is submitted as a Verbal Order with
  its details filled in, its visits do not wait. The signature is still collected.
- **New discipline** means no clinician of that discipline is seeing the patient now.
  This includes HHA, and a discipline that was discharged and starts again. RN and LVN
  are one discipline here (SN). So are PT and PTA, and OT and COTA.
- **Supplies:** once an order adds them to the plan of care, the clinician can order
  them. If the current code holds supplies for a signature, remove that hold.
- Visits that do not come from a Physician Order (intake, recert, rescheduling) do not
  wait.

### 3. What a waiting visit is

Mark it with the order it waits for, for example a nullable
`Patientvisit.heldForOrderFormId` (the order's `patient_form_id`). If the current code
stores this another way, keep that.

While a visit waits:

- `employeeId` is null and it stays null. Automatic assignment, "Assign to me" and the
  Scheduler cannot fill it.
- **It is not in the RIS Scheduler** (Pending, To Be Scheduled), and no request or
  notification goes to a clinician.
- It cannot be started, completed or marked missed. Return 409 with
  `This visit is waiting for the physician to sign the order.`
- It is not in clinicians' visit lists, late documentation or reminders.
- It is on the patient's calendars, and its date can still be moved or the visit
  cancelled.
- It counts as a planned visit for the frequency and for LUPA totals.

### 4. Release

Release the order's visits when **either** happens:

- the order is signed (from Ordina, or marked signed by hand), or
- it becomes a verbal order with its details filled in, for example after a correction.

In one transaction, clear the mark on every visit of that order that still waits. After
it commits, assign them the way a visit with no hold is assigned:

- **A new discipline's first visit** goes to the RIS Scheduler (Pending). Requests go
  out as usual.
- **Other visits** go to the clinician already set up for that discipline.

Also:

- Signing messages can arrive twice. A second one must not assign, notify or create
  anything again.
- If assignment fails after the release, the visit stays released with no clinician and
  shows in the Scheduler. It must not go back to waiting or disappear.
- If the visit's date has passed when the order is signed, release it and leave it for
  the Scheduler to pick a new date. Do not mark it missed.

### 5. When the order is not signed

| What happens | Waiting visits |
|---|---|
| QA sends the order back for correction | Keep waiting |
| The physician rejects the order | Cancel them. Keep the records |
| The order is deleted before it is signed | Cancel them, with the order's other changes |

Cancel means your existing `visitStatus = CANCELLED`. If the rejected or deleted order
added the discipline and it has no other visits, remove it from the care team too.

### 6. When a setting changes

- A new value applies to orders **submitted after** the change.
- Visits already waiting keep waiting for their signature. Visits already going ahead
  are not pulled back.

### 7. What the EMR reads

Add `heldForOrderFormId` (the order's `patient_form_id`, or null) to these answers:

| Endpoint | Where |
|---|---|
| `GET /patient-visits/calendar-by-patient/:from/:to/:patientId` | Each row (already used) |
| `GET /patient-visits/patient-schedule/:ptId/:ptEpisodeId` | Each item in `visits` |
| `GET /patient-visits/daily-list/:ptId/:date` | Each row |
| `GET /patient-visits/visit-details/:visitId` | Inside `visit` |

```json
{ "visitId": 50211, "clinician": null, "heldForOrderFormId": 12345 }
```

Without this field, the last three show "Unassigned" or "No clinician assigned".

In `POST /discipline/patient/:ptId/add-with-visits`, keep `waitingForSignature` as true
or false on each item in `visits`. The EMR counts them and tells the clinician.

## Do not change

- The order's own steps: submit, QA, send for signature, sign.
- The rule that Verbal or Non-Verbal must be chosen before Submit. It has its own file,
  `physician-order-verbal-choice-backend-spec.md`.
- Billing. A verbal order releases visits, but it is not a signature for billing.
- Visits that already have a clinician. Do not add a hold to old visits.

## What the frontend does

- **Establishment → Clinical → Visits** has the two switches. Each one saves at once.
- **EMR** shows "Waiting for signature" with an hourglass in place of the clinician, on
  the patient's calendars, the Schedule tab and Visit Details.
- For a waiting visit, Visit Details turns off Start Visit and hides Request for
  Clinician. "Assign to me" is hidden too.
- The server must still check all of this. The screens are not enough.

## Tests to add

| # | Case | Expected |
|---|---|---|
| 1 | Nothing saved, `GET` settings | Both false, `saved` false |
| 2 | An admin saves, then `GET` | The saved values |
| 3 | A user who is not an admin saves | 403, nothing changes |
| 4 | Agency A saves | Agency B's settings do not change |
| 5 | ProHealth settings, non-verbal order adds PT | PT's first visit waits. No clinician, not in the Scheduler, nobody notified |
| 6 | Same as 5, with two later PT visits | They wait too |
| 7 | Same as 5, but a verbal order | Nothing waits. The first visit goes to the Scheduler |
| 8 | ProHealth settings, non-verbal order adds SN visits, SN already sees the patient | They go ahead and are assigned |
| 9 | Same as 8, with `holdFrequencyVisits` On | They wait |
| 10 | An order removes visits, both settings On | Removed on Submit |
| 11 | An order adds supplies, both settings On | The clinician can order them at once |
| 12 | The order in 5 is signed | The visit is released once and is in Pending |
| 13 | The same signing message arrives again | No second assignment or notification |
| 14 | The order in 9 is signed | Visits go to the clinician already set up |
| 15 | Start, complete or mark missed a waiting visit | 409, nothing changes |
| 16 | The physician rejects the order in 5 | Its visits are cancelled. PT is off the care team |
| 17 | The order in 5 is deleted before signing | Same as 16 |
| 18 | A setting is turned Off while visits wait | They keep waiting. The next order does not |
| 19 | A discharged discipline is added again | Treated as a new discipline |
| 20 | The order is signed after the visit's date | Released, not missed, in the Scheduler |
| 21 | Each endpoint in section 7, one waiting and one normal visit | The order's id, and null |

## Done when

- All the tests above pass, and the existing tests and the build still pass.
- On a test server with ProHealth's settings: a non-verbal order that adds PT shows
  "Waiting for signature" in the EMR and nothing in the Scheduler. After signing, the
  visit is in Pending.
- On the same server, extra SN visits are assigned as soon as the order is submitted.

## Please confirm

The client did not say these. We chose the safest answer. Tell us if the current code
does something else, before you change it.

1. A new discipline's later visits wait together with its first visit.
2. A rejected order cancels its waiting visits.
3. A setting change does not affect visits that already wait.
4. A visit whose date has passed is released for the Scheduler to give a new date.

## Report back

1. The done / different / missing list from "How to work".
2. Which files changed, any new migration or script, and the test results.
3. The command the backend developer must run to set ProHealth.
4. Whether supplies were held before, and where you removed it.
5. Your answers to "Please confirm", and anything that contradicts this file.
