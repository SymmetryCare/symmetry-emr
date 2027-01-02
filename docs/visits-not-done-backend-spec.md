# Visits not done on an earlier day (task 16)

Backend spec for `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.
Written 2 Jan 2027 by the EMR frontend team, from the client call of 28 December 2026.

## 1. Goal

A clinician had a visit yesterday and did not start it, reschedule it or mark it missed.
The next time they open the EMR, they must deal with it **before doing anything else**.
The visit does **not** go back to the Scheduler on its own.

The EMR shows a popup that cannot be closed. Each visit has three choices:

| Choice | What the EMR calls |
|---|---|
| Start Late (a reason is required) | `PATCH /patient-visits/:id` with `onWay` and the new `lateStartReason` |
| Reschedule | `PATCH /patient-visits/:id`, as today |
| Missed Visit | `PATCH /patient-visits/:id/mark-missed`, as today |

The backend has two jobs:

1. **Return the unhandled visits** (new endpoint, section 3).
2. **Save the late reason** (section 4).

The frontend is finished and waits for the endpoint. Until it exists, the EMR gets a 404
and shows no popup.

## 2. How to work

1. The code references come from a **25 July 2026 copy** of the backend. The real code is
   newer. Use them to find the right place, not as facts.
2. Read today's code first. Change only what is missing, and report what is already there.
3. If the code contradicts this file, ask the backend developer instead of guessing.
4. Keep existing API fields and response shapes. This file only **adds**.
5. Visit times are the clinic's wall-clock time in UTC fields: 9:00 AM is `T09:00:00Z`.
   Use UTC methods, never `setHours` or `setDate`. Reuse the project's helpers if they
   exist (`wallClockNow` and `dayBounds` in `scheduling-request.rules.ts`).
6. Do not run migrations, scripts or data changes on a shared, staging or production
   database. The backend developer does that.

## 3. New endpoint: the unhandled visits

`GET /patient-visits/clinician/unhandled?date=2027-01-02`

- Any signed-in clinician or assistant. The employee comes from the **token**, never from
  the request.
- `date` is the clinic's today, sent by the EMR. Return **400** if it is not a valid
  `YYYY-MM-DD`. If it is missing, use the clinic's own today.
- Do not use the server's clock for "today". It runs in UTC, so in the US the next day
  starts in the afternoon, and visits still planned for this evening would block people.

Answer, oldest visit first:

```json
{
  "visits": [
    {
      "visitId": 50211,
      "patientId": 812,
      "patientName": "First Last",
      "visitTypeName": "Physical Therapy Visit",
      "visiteDateTimeFrom": "2027-01-01T09:00:00.000Z",
      "visitDateTimeTo": "2027-01-01T10:00:00.000Z",
      "onWay": false,
      "isVisitCompleted": false,
      "isVisitMissed": false
    }
  ]
}
```

With nothing to handle, return `200` and `{ "visits": [] }`.

### Which visits to return

**All** of these must be true:

| Rule | Why |
|---|---|
| The visit belongs to this user, by the same rule as `GET /patient-visits/clinician/today/list` (`buildAssignmentWhere`) | A visit given to an assistant shows for the assistant, not for the clinician |
| `visiteDateTimeFrom` is before the start of `date` | Today's visits are never listed |
| `visiteDateTimeFrom` is on or after the start date of this feature (below) | Old data must not block anyone |
| `onWay`, `isVisitCompleted` and `isVisitMissed` are all false | Otherwise it is already handled |
| No visit note of this visit is submitted, in QA or completed | The visit was done |
| `visitStatus` is not `CANCELLED` or `PAUSE` | Cancelled, or the treatment is on hold |
| The patient is not discharged | Nothing is left to do |
| The visit is not waiting for a signed Physician Order (`heldForOrderFormId`) | It cannot be started yet |
| It is not a New Visit Request the clinician has not accepted yet | They never took the visit |

Be careful with these:

- **Rescheduled visits.** Do not filter on `isRescheduled`. A visit moved to a later day
  has a later date, so it is not listed. If that day also passes, it **must** be listed.
- **Every earlier day counts**, not only yesterday. After a weekend, Friday's visit is
  still there.
- **Empty `visitStatus`.** Most visits have null. In Prisma, `{ not: 'CANCELLED' }` also
  drops the null rows. Include null on purpose.
- **Submitted notes.** Match by `visitId`. `getPendingVisitsPopup` also hides all visits
  of a patient who has any submitted form without a `visitId`. Do not copy that.
- **Every listed visit must be possible to handle.** If starting, rescheduling and missing
  are all refused for a visit, the clinician is locked out of the EMR. If you find such a
  case, leave that visit out and report it.

### Start date of the feature

Add a setting for the first day that counts, for example `UNHANDLED_VISITS_FROM=2027-01-15`,
in the same place as the project's other settings. Visits before it are never returned.
If it is not set, return an empty list. The backend developer picks the date at release.

### Speed

The EMR calls this each time it opens. Use one query for the visits and one each for
patients and visit types. No query per visit. Check that an index covers `employeeId` and
`visiteDateTimeFrom`.

## 4. Save the late reason

The EMR sends this when the clinician picks Start Late:

```json
PATCH /patient-visits/50211
{ "onWay": true, "lateStartReason": "Car broke down" }
```

It can also hold `episodeEndType`, as today.

1. Add two nullable columns to `Patientvisit`, with a migration:
   - `lateStartReason` (text)
   - `lateStartedAt` (date and time, clinic wall-clock time like the visit times)
2. Add `lateStartReason` to `UpdatePatientVisitDto`: optional string, trimmed, 1 to 2000
   characters. **This matters:** the validation pipe uses `whitelist: true`, so a field
   that is not in the DTO is dropped with no error, and the reason would be lost.
3. Save both when `onWay` goes from false to true **and** the visit's date is before the
   clinic's today. In any other request, ignore `lateStartReason`.
4. Set `lateStartedAt` on the server. Do not accept it from the request.
5. Do **not** change `visiteDateTimeFrom`, `visitDateTimeTo` or `isRescheduled`. The
   planned time stays, and `lateStartedAt` shows when it really started.
6. If a past visit is started **without** a reason, still allow it. The mobile app starts
   visits too and does not send one. Write a warning to the log.
7. Return both fields from `GET /patient-visits/:id` and
   `GET /patient-visits/visit-details/:visitId`, so they can be shown later.

### A refused start must change nothing

In the July copy, `update()` saves `onWay: true` first. Later it checks for assistant forms
waiting for review and returns 400. The visit then counts as started although the start
was refused. It would leave the popup with no visit note opened.

If this is still so, do that check **before** saving.

## 5. Do not change

- The Scheduler. Do not unassign these visits or send them back to Pending.
- Who may reassign a visit. "Request for Clinician" is separate.
- Sick leave and PTO.
- The rules for rescheduling and for missed visits.

## 6. What the frontend does

- Loads the list when the clinician desktop opens (login or refresh), when the day
  changes, and after each action.
- Covers the whole EMR while the list is not empty. Only Log Out also works.
- Only for the clinician desktop. QA, Coder and Clinical Manager do not get it.
- Drops rows that are today or later, started, completed or missed.
- If the list cannot be loaded, the EMR stays open.

## 7. Tests to add

`date` is 2 January 2027 and the start date is 1 December 2026, unless the case says more.

| # | Case | Expected |
|---|---|---|
| 1 | Visit on 1 January, nothing done | Listed |
| 2 | Visit on 2 January at 00:00, and one at 20:00 | Not listed |
| 3 | Visit on 1 January at 23:30 | Listed |
| 4 | Visit on 28 December, nothing done | Listed, before the one in case 1 |
| 5 | Visit on 30 November | Not listed |
| 6 | The start date is not set | Empty list |
| 7 | Started, completed, or missed | Not listed |
| 8 | Moved from 1 January to 3 January | Not listed |
| 9 | Moved from 30 December to 1 January, not done | Listed |
| 10 | `visitStatus` null, and `RESUME` | Listed |
| 11 | `visitStatus` `CANCELLED`, and `PAUSE` | Not listed |
| 12 | The visit's note is submitted | Not listed |
| 13 | Another form of the patient is submitted, with no `visitId` | Listed |
| 14 | Visit given to an assistant | Listed for the assistant only |
| 15 | Another clinician's visit | Not listed |
| 16 | Discharged patient, waiting for signature, or request not accepted | Not listed |
| 17 | `date=abc` | 400 |
| 18 | The server's clock is 3 January 01:00 UTC, `date=2027-01-02`, visit on 2 January | Not listed |
| 19 | Start a past visit with a reason | Reason and `lateStartedAt` saved, visit times unchanged, no longer listed |
| 20 | Start a past visit with no reason | Works, `lateStartReason` is null, warning in the log |
| 21 | Start today's visit with a reason | Works, both fields stay null |
| 22 | `lateStartReason` of spaces only, and of 2001 characters | 400, nothing saved |
| 23 | Start is refused because assistant forms wait for review | 400, `onWay` still false, still listed |
| 24 | Mark missed, and reschedule to a later day | No longer listed |

## 8. Done when

- All the tests above pass, and the existing tests and the build still pass.
- On a test server, a clinician with an untouched visit from yesterday signs in and sees
  the popup. After Start Late, Reschedule or Missed Visit, the visit leaves the list, and
  with the last one the popup goes away.

## 9. Please confirm

The client did not say these. We chose the safest answer. Tell us before you build
something else.

1. Starting late keeps the planned visit date. Check what payroll and billing read, and
   tell us if they need the real start time.
2. Visits from before the release are not listed.
3. Visits on treatment hold are not listed.

## 10. Report back

1. What already existed, what you changed, which files, and the migration.
2. Test results.
3. The setting's name and where the backend developer sets it.
4. Any visit that can be listed but not handled.
5. Your answers to section 9, and anything that contradicts this file.
