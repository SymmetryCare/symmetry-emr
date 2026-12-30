# Physician Orders for every Plan of Care section (backend spec)

Written 30 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma).

## Goal

The client's rule (18 Dec 2026): once the Plan of Care has gone out for signature,
any change on it needs a Physician Order. Today only **Medications** and
**Allergies** do this. The other sections save the change and no order is made, so
the physician never sees it.

The EMR screens are ready. They need three new endpoints, plus a record of which
Plan of Care changes are not in an order yet.

| Section | `section` key |
|---|---|
| Eligibility | `eligibility` |
| Diagnosis | `diagnosis` |
| DME/Supplies | `dme-supplies` |
| Safety Measures | `safety-measures` |
| Nutritional Requirements | `nutritional-requirements` |
| Functional Limitations | `functional-limitations` |
| Activities Permitted | `activities-permitted` |
| Mental Status | `mental-status` |
| Prognosis | `prognosis` |
| Interventions/Goals | `interventions-goals` |
| Advance Directives | `advance-directives` |
| Rehab Potential | `rehab-potential` |
| Discharge Planning | `discharge-planning` |

Medications, allergies and visit frequencies keep the order flows they have. Do not
return them from these endpoints.

## How to work

1. **Read the current code first.** We only have a copy from 25 July 2026, and it has
   no `/plan-of-care` module, so we have not seen the code this changes.
2. **Copy the allergy flow.** It already does the same job for one section: find the
   code behind `GET /patient-allergies/order-status`, `POST /physician-orders/allergies`
   and `POST /physician-orders/form/:patientFormId/allergies`. Reuse its services for
   creating the form, combining, the S-BAR and deleting. Do not build a second version.
3. Compare the code with each numbered section below and list: done, different or
   missing. Change only what is different or missing.
4. If the code contradicts this file, stop and ask the backend developer.
5. Use the project's own patterns for permissions, transactions, errors and tests.
   Every endpoint here needs the same patient access check as the Plan of Care ones.
6. Do not run migrations, scripts or data changes on a shared, staging or production
   database. The backend developer does that.

## What to change

### 1. Record each change that has no order yet

After the Plan of Care has gone out for signature, saving any section must record what
changed. These calls stay exactly as they are; only the recording is new:

- `PATCH /plan-of-care/patient/:id/sections/:sectionKey`
- `PATCH /plan-of-care/patient/:id/diagnoses`
- `PATCH /plan-of-care/patient/:id/eligibility`
- `PATCH /plan-of-care/patient/:id/interventions-goals`
- any visit note or form that writes to the Plan of Care

Each record needs: patient, episode, section, item, kind, a text for the clinician, the
values before and after, who changed it and when, and the order it is in (empty at first).

Rules:

- **Before the Plan of Care goes out, record nothing.** Changes go straight in.
- **Compare with the last ordered value**, or with the original Plan of Care if the
  item was never ordered. Do not compare with the last save.
- **One open record per item.** If the item changes again before it is ordered, update
  that record and keep its id.
- **Undone means gone.** If the item is back to its last ordered value, delete the open
  record. The same applies to an item added and then removed before any order.
- Changing an item after its order makes a **new** record. The old order is not touched.
- `kind` is `new`, `changed` or `removed`.
- Item ids must not change when a section is saved again. If saving deletes and
  recreates the rows today, fix that first, or every item will look new.
- Save the section and its records in one transaction.

What counts as a change:

| Section | Item (`itemKey`) | `changed` means |
|---|---|---|
| Checklist sections | `itemId` | The value typed into the option changed |
| Diagnosis | `diagnosisId` | The rating changed, or it moved between primary and secondary |
| Interventions/Goals | `itemId` | The text or the "achieve by" date changed |
| Eligibility | `homebound` | Anything under Homebound Status changed |
| Eligibility | `face-to-face` | Anything under Face to Face Encounter changed |

### 2. `GET /plan-of-care/patient/:patientId/order-status`

For the current episode:

```json
{
  "needsOrder": [
    { "changeId": 91, "section": "safety-measures", "itemKey": "412",
      "text": "Fall precautions", "kind": "new" },
    { "changeId": 92, "section": "dme-supplies", "itemKey": "30",
      "text": "Walker", "kind": "removed" }
  ],
  "ordered": [
    { "section": "diagnosis", "itemKey": "7",
      "patientFormId": 5521, "createdAt": "2026-12-21T17:05:00.000Z" },
    { "section": "safety-measures", "itemKey": "380",
      "patientFormId": null, "createdAt": "2026-12-01" }
  ]
}
```

- `needsOrder`: every open record, oldest first. `text` is shown as it is, so write it
  for a clinician: "Type 2 diabetes mellitus (E11.9)", not an id.
- `ordered`: the latest order of every other current item. An item that came with the
  original Plan of Care has `patientFormId: null` and the Plan of Care's date.
- An item is never in both lists.
- Before the Plan of Care goes out, both lists are empty.
- `itemKey` is always a string.

Until this endpoint exists, the EMR gets a 404 and works as it does today.

### 3. `POST /physician-orders/plan-of-care`

Makes **one** Physician Order (form 73) for the chosen changes, from any mix of sections.

```json
{ "patientId": 5, "changeIds": [91, 92], "combineWith": 5530 }
```

`combineWith` is optional. It is a pending order from today to write in, instead of
starting a new one. Answer: `{ "patientFormId": 5531 }`.

In one transaction:

1. Check that every change belongs to this patient and has no order. If one already has
   an order, answer 409 and change nothing. A double click must not make two orders.
2. With `combineWith`: the order must belong to this patient, be unsubmitted, and be
   from the same day. Otherwise answer 409.
3. Create the order the way the allergy flow does, including the patient brief in the
   S-BAR (question `731136002`).
4. In the Plan of Care question (`731136004`), select the choice for each section in the
   order. Keep the choices that are already selected.
5. Add the note from section 5 to the S-BAR.
6. Link the changes to the order.

Section to choice (the labels must match the form exactly):

| `section` | Choice |
|---|---|
| `eligibility` | Eligibility |
| `diagnosis` | Diagnosis |
| `dme-supplies` | DME |
| `safety-measures` | Safety Measures |
| `nutritional-requirements` | Nutritional Requirements |
| `functional-limitations` | Functional Limitations |
| `activities-permitted` | Activities Permitted |
| `mental-status` | Mental Status |
| `prognosis` | Prognosis |
| `interventions-goals` | Interventions for an intervention, Goals for a goal |
| `advance-directives` | Advance Directive |
| `rehab-potential` | Rehab Potential |
| `discharge-planning` | Discharge Planning |

If the change is a supply, also tick **Add Supplies** in Order Type (`731136003`).

### 4. `POST /physician-orders/form/:patientFormId/plan-of-care`

Used when the clinician opens a section from inside an order. The EMR saves the section
first, then calls this.

```json
{ "section": "dme-supplies" }
```

- Link every open change of that section to this order. Never create a second order.
- The patient comes from the order. If the order is already submitted or signed,
  answer 409.
- Answer `{ "note": "..." }`: the note for **all** the Plan of Care changes in this
  order, not only the ones just added. Answer `""` if there are none.
- Calling it twice gives the same result.
- Do **not** write the S-BAR or question `731136004` here. The form is open in the EMR,
  which puts the note in the S-BAR and saves it with the clinician's other answers.

### 5. The S-BAR note

The first line must be exactly this, because the EMR finds and replaces the part by it.
Leave **no blank line inside** the note, and one blank line before and after it.

```
Plan of Care changes for physician review and signature:
Safety Measures: added Fall precautions
DME/Supplies: removed Walker
Diagnosis: changed Heart failure (I50.9), rating 2 to 3
```

### 6. Deleting an order

`DELETE /physician-orders/form/:patientFormId` already takes back medications and
allergies. It must also take back these changes:

- A new item is removed, a changed item gets its old value back, and a removed item
  comes back.
- These changes do not go back to "Needs Order". They are undone.
- If a later order changed the same item, leave the item as it is and only remove the
  link to the deleted order.
- Add `planOfCare` to the `undone` counts. Diagnoses and interventions keep their own
  counts, so do not count them twice:

```json
{ "undone": { "medications": 0, "allergies": 0, "diagnoses": 1, "interventions": 0, "planOfCare": 2 } }
```

### 7. When the physician signs

Section 4 of `physician-order-status-backend-spec.md` covers signing. For these changes:

- The order becomes signed and can no longer be deleted.
- If the physician edits an item, save the edit in the Plan of Care, count it as signed,
  and notify the clinician. It must **not** show as "Needs Order".
- The order is an addendum. Do not rewrite the original signed Plan of Care document.

### 8. Patients who already have a Plan of Care

On the day this goes live, take the current Plan of Care as the starting point.
Otherwise every item of every patient would show "Needs Order".

- Old items show as ordered, with the Plan of Care's date and `patientFormId: null`.
- If this needs a script, give it a dry run that only prints counts, and make that the
  default. The backend developer runs it.

## Please confirm

The client did not cover these. Build the default unless you hear otherwise.

| Question | Default |
|---|---|
| Must these changes wait for the physician's signature before they take effect? | No. They show at once, like medications. Supplies do not wait (client, 28 Dec). We are asking the client about the others |
| What counts as the Plan of Care "going out"? | The moment it is sent to the physician for signature |
| The physician rejects the order | Keep the changes and show them as "Needs Order" again |
| The order of the secondary diagnoses changes, nothing else | No order |
| A new Plan of Care is sent at recert while changes are still open | The new Plan of Care includes them, so close the open records |

## Tests

1. Before the Plan of Care goes out, saving a section leaves both lists empty.
2. After it goes out, adding, changing and removing an item each give the right `kind`.
3. Changing the same item twice keeps one record with the same `changeId`.
4. Undoing a change removes its record. So does adding an item and then removing it.
5. Saving a section without changes records nothing, and item ids stay the same.
6. Eligibility gives `homebound` and `face-to-face` separately.
7. An original item has `patientFormId: null` and the Plan of Care's date.
8. One order can hold changes from two sections, with both choices selected.
9. Two requests at the same time for the same change make one order. The other gets 409.
10. `combineWith` works for today's unsubmitted order. It gives 409 for another day,
    another patient or a submitted order.
11. Writing in an open order links only that section's changes and returns the full note.
12. The note starts with the exact first line and has no blank line inside.
13. Deleting an order undoes new, changed and removed items and returns the counts.
14. Deleting an order keeps an item that a later order changed.
15. The physician's edit is saved and does not show as "Needs Order".
16. A user without access to the patient gets 403 on all three endpoints.
17. The medication and allergy order tests still pass.

## Where the EMR uses this

| What | File |
|---|---|
| Reads the status | `poc_order_status.dart` |
| The calls | `poc_manager.dart` (`getPocOrderStatus`, `createPocChangesOrderForm`, `addPocChangesToPhysicianOrder`) |
| The "needs a Physician Order" bar | `poc_orders.dart` |
| A section opened from an order | `poc_order_section_dialog.dart` |
| The S-BAR part | `order_sbar_note.dart` (`kPlanOfCareNoteHeading`) |
