# Physician Order statuses (backend spec)

**Written 2026-12-24**, from task 2.2 of the 23 Dec client call to-do. A Physician
Order moves through four states. The EMR already shows each one in the patient
chart, but the backend has to move the order from one state to the next and
list it where the clinician looks for unfinished work.

## The four states

| Step | Clinician / QA action | `Patient_Form.status` | Order state (`states[id]`) | Where it goes | EMR shows |
|---|---|---|---|---|---|
| 1. Saved | Save, no Submit | `PENDING` | `not_sent` | Nowhere. Not to QA, not to the physician | **Pending** (chart + Pending Documentation) |
| 2. Submitted | Submit | `SUBMITTED_BY_CLINICIAN` | `submitted` | QA (QA module) and the Clinical Manager | **Completed**, **QA Pending**, AI Summary link on |
| 3. QA approved | QA clicks Approve | `QA_APPROVED` | `sent_for_signature` | Ordina, for the physician's signature | **Completed**, **QA ✓**, **Sent for signature** |
| 4. Signed | Physician signs in Ordina | `QA_APPROVED` (or later) | `signed` | Back in the chart | **Completed**, **QA ✓**, **Signed ✓** |

QA can also send the order back. The status becomes `SENT_FOR_CORRECTION`, it shows
in the clinician's Need Correction list, and it is **not** sent to Ordina. When
the clinician submits the fix (`CORRECTED`), it goes back to QA (step 2).

## What the EMR does today

The EMR only writes the form status. Everything else is read back from the
backend.

| Action | Call |
|---|---|
| Save | `POST /patient-form/:patientFormId` `{subFormDataId, data}` (status untouched) |
| Submit | `PATCH /patient-form/:patientFormId` `{status: "SUBMITTED_BY_CLINICIAN"}` (or `"CORRECTED"` after a correction) |
| QA Approve | `PATCH /patient-form/:patientFormId` `{status: "QA_APPROVED"}` |
| QA Send For Correction | `PATCH /patient-form/:patientFormId` `{status: "SENT_FOR_CORRECTION"}` |
| Chart list | `GET /patient-form/emr?formCategory=physician_orders` → `status` per order |
| Order state | `GET /physician-orders/deletable?patientId&episodeId` → `{patientFormIds, states: {"<patientFormId>": "not_sent" \| "submitted" \| "sent_for_signature" \| "signed" \| "rejected"}}` |
| AI summary | `GET /ai-summary/form/:patientFormId` (the link is on once the status is a submitted one) |

Code: `physician_order_state.dart` (states and badges), `form_status.dart`
(which statuses count as Completed / QA Pending / QA ✓),
`physician_orders_screen.dart` (the chart row).

## What we need from the backend

### 1. Saved, not submitted

- Keep the order at `PENDING` / `not_sent`. Do not send it to QA, the Clinical
  Manager or Ordina.
- **List it in the clinician's Pending Documentation.** Today
  `GET /patient-visits/clinician/dashboard-summary` → `pendingDocumentation[]`
  only has visits, so a saved order never shows there. Please add a row for each
  saved, unsubmitted Physician Order of the clinician:

  ```json
  {
    "kind": "physician_order",
    "visitId": null,
    "patientFormId": 1234,
    "formName": "Physician Order",
    "patientId": 56, "patientName": "Stephen Lopez", "mrn": "1045652", "patientImgUrl": "...",
    "savedAt": "2026-12-23T18:20:00.000Z"
  }
  ```

  `visitId` can be `null` here: the EMR will open the row by `patientFormId`.
  The EMR needs a small change to accept a row with no visit; we'll make it once
  this format is agreed.

### 2. Submitted

- On `PATCH … {status: "SUBMITTED_BY_CLINICIAN"}`, set the order state to
  `submitted` and put the order in:
  - the QA queue: `GET /patient-form/my-tasks?tab=pending_review` for the QA
    Coordinator;
  - the Clinical Manager's order list.
- Do **not** send it to Ordina yet.
- The AI summary must be available: `GET /ai-summary/form/:patientFormId`
  returns it for a submitted order. Generating it at Submit would make the link
  open at once.

### 3. QA approved

- On `PATCH … {status: "QA_APPROVED"}`, send the order to Ordina and set the
  order state to `sent_for_signature`.
- On `SENT_FOR_CORRECTION`, do not send it. Put it in the clinician's Need
  Correction list (`my-tasks?tab=needs_correction`), as for other forms.

### 4. Signed

- When Ordina reports the signature, set the order state to `signed`. If the
  physician rejects it, set `rejected`.
- Please also return when it was signed (for example `signedAt` next to
  `states`), so the chart can show the date in the badge's tooltip.

### Related: verbal orders (task 3.1.5)

When the Verbal Order section is filled in, the order counts as signed at once
(Jackie, 23 Dec). The chart should then show a **VO ✓** tag next to Signed / QA.
Please return a flag per order, for example `verbalOrders: [patientFormId, …]` in
the same `/physician-orders/deletable` response.

## Questions for the backend team

1. Does the Clinical Manager get the order at Submit (with QA), or only after QA
   approves it? The to-do says at Submit.
2. Is sending to Ordina automatic on `QA_APPROVED`, or does someone click a
   button?
3. Does a verbal order still go to QA before Ordina? (Jackie: it is still sent to
   the physician for signature.)

## How to check

1. As a clinician, open a patient → Physician Orders, create an order, fill the
   S-BAR and click **Save** only. Expect **Pending** in the chart and a row in
   the dashboard's Pending Documentation.
2. Open it and click **Submit**. Expect **Completed** + **QA Pending**, the AI
   Summary link working, and the order in QA's Pending Review and the Clinical
   Manager's list.
3. As QA, open it and click **Approve**. Expect **QA ✓** + **Sent for signature**,
   and the order in Ordina.
4. Sign it in Ordina. Expect **Signed ✓** in the chart.
