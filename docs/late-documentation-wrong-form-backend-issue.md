# Late Documentation opens the wrong form (backend issue)

**Reported 2026-12-08.** For some patients, a Late Documentation row for an
**OASIS RN Cert** visit opens a **Skilled Therapy Visit** form instead. It happens in
both the dashboard "Late Documentation" popup and the Patient Chart's Late
Documentation list. Need Correction and Pending open the right form.

## Where the form comes from

The app does not choose the form. It opens exactly the `patientFormId` the backend
sends for that visit:

```
GET /patient-visits/clinician/dashboard-summary
  lateDocumentation[]: { visitId, patientId, visitType, patientFormId, ... }
        │
        ▼
GET /patient-form/id/{patientFormId}   → formName "Skilled Therapy Visit"
```

So for these visits, `lateDocumentation[].patientFormId` points to a `Patient_Form`
whose form is not the visit's form. Need Correction and Pending are not affected:
those lists come from the form records themselves, so their names always match.

## What to check

For the affected visit (the app logs it, see below):

```sql
SELECT patient_form_id, form_id, "visitId", patient_id, episode_id, status
FROM "Patient_Form"
WHERE patient_form_id = :patientFormId          -- the id the summary sent
   OR "visitId" = :visitId;                      -- every form linked to the visit
```

Likely causes:

1. **dashboard-summary looks the form up by something other than `visitId`**,
   such as patient + episode + clinician / discipline, and picks another visit's form
   (here a therapy visit's).
2. **Start Visit created the visit's `Patient_Form` with the wrong `form_id`**, for
   example from the clinician's discipline instead of the visit type.
3. **One `Patient_Form` is shared by several visits.**

## Expected

`lateDocumentation[].patientFormId` (and `pendingDocumentation[]`) is the
`Patient_Form` whose `visitId` is that visit, and its form matches the visit type.
Send `null` when the visit has no form yet; the app then shows "No note has been
started for this visit yet."

It would also help if `GET /patient-form/id/{id}` returned `visitId`. The app could
then refuse to open a form that belongs to another visit.

## Getting the ids

Since 2026-12-08 the app writes one line to the browser console each time a Late
Documentation form is opened:

```
[OPEN-VISIT-FORM] patientId=… visitId=… visitType="OASIS RN Cert" patientFormId=… -> formId=… formName="Skilled Therapy Visit" chart=… episode=…
```
