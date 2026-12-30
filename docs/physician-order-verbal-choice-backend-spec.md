# Physician Order: Verbal or Non-Verbal is required (backend spec)

Written 30 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.

## Goal

A clinician must choose **Verbal Order** or **Non-Verbal Order** before submitting a
Physician Order. Nothing is chosen in advance. (Client call, 28 Dec 2026.)

The EMR already blocks Submit without a choice. The backend must check it too, so an
older app version or a direct API call cannot submit an order without one.

| Action | No choice made |
|---|---|
| Save, or autosave (`draft: true`) | Allowed |
| Submit | **Refused with 409** |

No database change and no migration are needed.

## How to work

1. We only have a copy of your code from 25 July 2026. File and function names below
   come from it. **Read the current code first.** If it contradicts this file, stop
   and ask.
2. If part of this is already built, keep it and only add what is missing.
3. Use the project's existing patterns for validation errors and tests.
4. Do not run migrations or change data on a shared, staging or production database.

## Where the choice is saved

The Physician Order is form **73**, sub form **1136**. In the July copy the constants
are named `PHYSICIAN_DME_FORM_ID` and `PHYSICIAN_DME_SUBFORM_ID`. Confirm both ids.

The answers are in `Patient_SubForm_Data.data.questions`. The choice is the question
with `question_type_id` **731136005**, in its sub question with `question_id` **1**:

```json
{
  "question_type_id": 731136005,
  "questions": [
    {
      "question_id": 1,
      "type": "RADIO",
      "options": [
        { "index": 0, "label": "<b>Verbal Order</b>", "value": "<b>Verbal Order</b>", "selected": true },
        { "index": 1, "label": "<b>Non-Verbal Order</b>", "value": "<b>Non-Verbal Order</b>", "selected": false }
      ]
    }
  ]
}
```

- **Read only `selected`.** `value` is always filled in, even when nothing is chosen.
- Find the question and sub question by their ids, not by their position in the list.
- Labels contain HTML. To compare one, remove the tags and ignore upper and lower case.

## What to change

### 1. One function that reads the choice

Add one function that takes the saved answers and returns one of these:

| Result | When |
|---|---|
| `verbal` | Only the Verbal Order option is selected |
| `non_verbal` | Only the Non-Verbal Order option is selected |
| `none` | Neither is selected, or both are |
| `not_in_form` | The saved answers do not contain this question |

**Do not guess `verbal`** because "Verbal Order received from" has text in it. The
clinician must have made the choice.

### 2. Refuse Submit when the result is `none`

Check the answers **saved in the database**. The EMR saves the form with
`POST /patient-form/:patientFormId` and then changes the status, so the status request
does not contain the answers.

| Request | When to check |
|---|---|
| `PATCH /patient-form/:patientFormId` | `status` is `SUBMITTED_BY_CLINICIAN` or `CORRECTED` |
| `PATCH /patient-visits/:visitId/approve-assistant-form/:formId` | A clinician approves an order an assistant filled in |

- Check only form 73. Every other form works as it does today.
- The check applies to every role that sends these requests, managers included.
- **Check before writing anything.** In the July copy, `updatePatientFormStatus` changes
  an assistant's `SUBMITTED_BY_CLINICIAN` to `PENDING_REVIEW` and can mark the visit
  completed. The check must come before that.
- When refused, nothing changes: no status, log, QA assignment, notification, visit
  change or message to Ordina.

Return **409** in the format your other clinician checks use:

```json
{
  "code": "VERBAL_CHOICE_REQUIRED",
  "message": "Choose Verbal Order or Non-Verbal Order before submitting.",
  "issues": [
    {
      "severity": "BLOCK",
      "message": "Choose Verbal Order or Non-Verbal Order before submitting."
    }
  ]
}
```

The EMR shows this message to the clinician as it is written, so keep it in plain
words. If your codes follow another naming style, use that style for `code`.

**If the result is `not_in_form`, allow Submit and write a warning log** with the
`patient_form_id`. The EMR draws the form from the saved answers, so the clinician
cannot see the question and could never fix the order.

### 3. Say it before Submit too

The EMR calls `GET /patient-form/:patientFormId/submit-warnings` just before it
submits. When the result is `none`, add the same message to `blocking`:

```json
{
  "warnings": [],
  "blocking": ["Choose Verbal Order or Non-Verbal Order before submitting."]
}
```

This endpoint is not in our July copy. Keep its current response and only add to
`blocking`. Step 2 is still needed.

### 4. Never choose in advance

- A new Physician Order must start with `selected: false` on **both** options. This
  includes orders the system creates, for example after a medication change or for a
  new discipline.
- Do not copy the choice from an earlier order, and do not let AI fill it in.
- If any backend code **submits** a Physician Order without a clinician, stop and ask
  us. That order would now be refused.

## Do not change

- **Drafts.** Save and autosave must accept an order with no choice.
- **Orders already submitted.** Do not change them or fill in a choice for them.
- **QA and later steps.** `QA_APPROVED`, `SENT_FOR_CORRECTION`, signing and Ordina do
  not get this check, so an old order with no choice can still move forward. If QA
  sends it back, the clinician must choose before submitting it again.
- **The other verbal order fields** (received by, received from, date and time). They
  belong to task 3.2.
- **The verbal flag** in `GET /physician-orders/deletable` (`verbalOrders`) for orders
  that are already submitted.

## What the EMR does (done)

- Submit is blocked with a popup that lists the missing choice. A red line then shows
  under the two options until one is chosen.
- After Verbal Order is chosen, its four fields are required too.
- Save and autosave still work with no choice.
- A 409 from Submit, or a message in `blocking`, shows in a popup and the form stays
  open.

## Tests to add

| # | Case | Expected |
|---|---|---|
| 1 | Submit, nothing selected | 409. Status, logs, assignments and visit unchanged |
| 2 | Submit, Verbal selected and its details filled in | Submitted as today |
| 3 | Submit, Non-Verbal selected | Submitted as today |
| 4 | Submit, nothing selected but "received from" has text | 409 |
| 5 | `CORRECTED`, nothing selected | 409 |
| 6 | An assistant submits, nothing selected | 409. Not moved to `PENDING_REVIEW`, visit not completed |
| 7 | A clinician approves an assistant's order, nothing selected | 409. Status unchanged |
| 8 | Save and autosave, nothing selected | Saved |
| 9 | Submit an order whose answers do not contain the question | Submitted, with a warning in the log |
| 10 | QA approves an old order with no choice | Approved as today |
| 11 | Submit another form, such as a visit note | Works as today |
| 12 | `submit-warnings`, nothing selected | The message is in `blocking` |
| 13 | A new order | Both options have `selected: false` |

## Done when

- All the tests above pass, and the existing tests still pass.
- The build passes.
- In the EMR on a test server: an order can be saved with no choice, cannot be
  submitted with no choice, and can be submitted after choosing Non-Verbal Order.

## Report back

1. Which files changed, and the test results.
2. Whether form 73, sub form 1136 and question 731136005 are correct in the current code.
3. The `code` you used, if it is not `VERBAL_CHOICE_REQUIRED`.
4. Every place in the backend that creates or submits a Physician Order by itself.
5. Anything in the current code that contradicts this file.
