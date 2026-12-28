# Test data for tasks 2.2 to 2.6

We need **new staff logins and new patients** on the ProHealth server. We will use them to
test tasks 2.2 to 2.6, and the other flows of the apps.

All patients on ProHealth are mock data today. So add these as **normal ProHealth staff and
patients**. No separate company, no `isTestData` mark and no new filters are needed.

This file replaces `task-2.2-test-data.md`.

| Part | What it is |
|---|---|
| 1 | Seeding in ProHealth |
| 2 | The logins we need |
| 3 | Rules for the seed script |
| 4 to 8 | The patients for tasks 2.2, 2.3, 2.4, 2.5 and 2.6 |
| 9 | Patients for the other flows |
| 10 | What to send back to us |

---

# Part 1. Seeding in ProHealth

**Check this first:** if you know of any **real** patient on this server, stop and tell us
before you run anything.

These effects are **fine**, because everything is mock data. Do not write code to stop them:

| Effect | Why it is fine |
|---|---|
| The new QA and Coder get notes of other mock patients | They have the fewest forms, so `autoAssignLeastLoaded` chooses them |
| New Visit Requests show for every clinician of the discipline | This is how the app works |
| The new patients show in Case Conference, Intake, Scheduler, QA and Billing, and in the counts | They are normal patients |
| The `TEST1` and `TEST2` LUPA rows are in the shared table | No other patient has these group codes |

These rules **still apply**:

1. **Send nothing to real people.** Use made-up emails, phone and fax numbers for patients
   and physicians. Do not send claims, eligibility checks or EVV for these patients to a
   real payer. Only the login code emails to the new logins must work.
2. **Do not change existing users, patients or visits.** Other people test with them.
3. **Run the 2.5 job with care.** It works on all patients. See Part 7.
4. **Remove this data before the first real patient is added**, with the clean-up command
   from Part 3. Remove the LUPA test rows too.

---

# Part 2. The logins we need

All of them are **new**. Do not use existing users.

## Staff

| Short name | Role | Used in |
|---|---|---|
| RN 1 | RN, the main test clinician | EMR, clinician app |
| RN 2 | RN | EMR, clinician app |
| LVN 1 | LVN, works under RN 1 | EMR, clinician app |
| PT 1 | PT | EMR, clinician app |
| PTA 1 | PTA, works under PT 1 | EMR, clinician app |
| OT 1 | OT | EMR, clinician app |
| COTA 1 | COTA, works under OT 1 | EMR, clinician app |
| ST 1 | ST | EMR, clinician app |
| HHA 1 | HHA, works under RN 1 | EMR, clinician app |
| MSW 1 | MSW | EMR, clinician app |
| Manager 1 | Clinical Manager | EMR |
| QA 1 | QA | EMR |
| QA Coordinator 1 | QA Coordinator | QA Coordinator app |
| QA Manager 1 | QA Manager | QA Manager app |
| Coder 1 | Coder | EMR |
| Office 1 | Intake and Scheduler | Referral, Intake and Scheduler app |
| Billing 1 | Billing | Billing app |
| Admin 1 | Admin, all modules | Establishment, HR and the other apps |

Each staff login needs:

- A real, active login, made the normal way. Sign-in goes through the **company login
  server** (`company-auth/sign-in`), so a row in the EMR database alone is not enough.
- The right role, department, employee type and module permissions, so the right
  dashboard opens.
- Finished onboarding, and valid licences and documents.
- An office, a zone and coverage areas that match the test patients' addresses.
- Work hours on every day, also at the weekend, and pay rates (for Timesheet).
- A name that starts with "Test", for example "Test RN One", so it is easy to find.

## Patients

Two patients also need a login for the patient app (Get Well): **F-1** and **F-2** from
Part 9. This app signs in with a code sent by email.

## Emails and passwords

- Use email addresses that **Zeel can open**, because login codes go there. Ask Zeel for
  the addresses.
- Send the logins and passwords **privately**. Do not write them in this file or in the
  code.

---

# Part 3. Rules for the seed script

1. Calculate all dates from the day the script runs. The dates in this file are an
   **example for 12/29/2026**.
2. "Today" is the clinic's day (US Pacific).
3. The script can run again. A second run **resets only this test data**. We will ask for
   it often, because the data is out of date after one day.
4. Also make a clean-up command that removes only this test data.
5. **Do not insert the next episode, a discharge form or a changed visit yourself.**
   Where this file says "real code", call the same function the app calls. If you insert
   the result, we do not test your code.
6. If the normal seed adds an Episode 2 to everyone, turn that off for these patients.
7. Give the visits of one clinician different times. Short visits are fine.

## Data every patient needs

Use this unless the patient's own text says something else.

| Data | Value |
|---|---|
| Name | "Test" and the number, for example "Test 22-1" |
| Status | Admitted |
| Chart | Chart 1 |
| Episode 1 | SOC date to SOC date + 59 days, the same for every discipline |
| Primary insurance | Traditional Medicare, active for the whole time |
| Marketer | A ProHealth user. The July copy uses the marketer to find the patient's company |
| Physician, diagnosis, address, phone | Made-up values, with an address in the zone of the new staff |
| SOC visit | Completed on the SOC date, with its OASIS form finished |
| Older visits | 1 or 2 completed visits per discipline, before the recert window. The patients of Part 8 have their own visit list |
| Authorization | Active, with enough visits left |
| Clinicians | RN 1, PT 1, OT 1, ST 1, HHA 1 and MSW 1 |

## Visits marked "today"

- The visit has a time today and is not started.
- The form is linked to the visit and assigned to its clinician.
- The required answers are already filled in, so we only need to press Submit.

## Hospital data

When a patient "went to hospital", add a completed Transfer OASIS on the given date.
When the patient "came home", add the hospital discharge date and an ROC order.

---

# Part 4. Task 2.2: next episode after a recert

**The rule:** when the recert visit is completed, the next 60-day episode is created in
the same chart. It starts the day after the current one ends. An ROC keeps the episode.

**Deploy first:** tasks 2.1 and 2.2. Patient 22-7 also needs task 2.4.

| Patient | SOC date | Episode 1 ends | Today is |
|---|---|---|---|
| 22-1 Recert today | 11/04/2026 | 01/02/2027 | Day 56 |
| 22-2 Recert on the last day | 10/31/2026 | 12/29/2026 | Day 60 |
| 22-3 Recert done, Episode 2 not started | 11/02/2026 | 12/31/2026 | Day 58 |
| 22-4 Recert done, Episode 2 started | 10/28/2026 | 12/26/2026 | Day 63 |
| 22-5 Recert missed | 11/02/2026 | 12/31/2026 | Day 58 |
| 22-6 Plain ROC | 11/20/2026 | 01/18/2027 | Day 40 |
| 22-7 ROC/Recert | 11/03/2026 | 01/01/2027 | Day 57 |
| 22-8 Second recert | 09/05/2026 | 11/03/2026 | Day 116 (day 56 of Episode 2) |

**What to seed**

- **22-1:** RN, PT and OT. One normal visit **today** for each. No decision saved. Only
  Episode 1.
- **22-2:** RN, decision Recert. Recert OASIS visit (form 47) **today**. Only Episode 1.
- **22-3:** RN and PT, both with the decision Recert. RN Recert OASIS on 12/27/2026
  (day 56), completed with the **real code**. PT normal visit **today**. RN normal visit
  planned on 01/01/2027 (day 61).
- **22-4:** RN, decision Recert. Recert OASIS on 12/23/2026 (day 57), completed with the
  **real code**. RN normal visit **today**.
- **22-5:** RN, decision Recert. Recert OASIS visit (form 47) **today**. No other RN visit
  in the window. Only Episode 1.
- **22-6:** RN and PT. Went to hospital 12/22/2026, came home 12/28/2026. RN ROC visit
  (form 6) **today**. Only Episode 1.
- **22-7:** RN. Went to hospital 12/22/2026, came home 12/28/2026. RN ROC/Recert visit
  (form 10) **today**. Only Episode 1.
- **22-8:** RN. Recert OASIS on 10/30/2026 (day 56 of Episode 1), completed with the
  **real code**. This makes Episode 2: 11/04/2026 to 01/02/2027. For Episode 2: decision
  Recert, and a Recert OASIS visit (form 47) **today**. No Episode 3.

**What we will check**

| Patient | What we do | Correct result |
|---|---|---|
| 22-1 | RN saves Recert, OT saves Discharge | Still no Episode 2 |
| 22-1 | RN completes the Recert OASIS | Episode 2: 01/03/2027 to 03/03/2027. Episode 1 stays current |
| 22-1 | PT saves Recert after that | PT gets Episode 2 with the same dates. OT does not |
| 22-2 | RN completes the Recert OASIS | Episode 2: 12/30/2026 to 02/27/2027 |
| 22-3 | Open the chart, then PT completes today's visit | Episode 2 is 01/01/2027 to 03/01/2027, not current. The PT note is in Episode 1. The RN visit on 01/01/2027 is in Episode 2 |
| 22-4 | Open the chart | Episode 2: 12/27/2026 to 02/24/2027, and it is current |
| 22-5 | Mark the visit as missed | No Episode 2 |
| 22-6 | RN completes the ROC | No Episode 2. Episode 1 keeps its dates |
| 22-7 | RN completes the ROC/Recert | Episode 2: 01/02/2027 to 03/02/2027 |
| 22-8 | RN completes the second Recert OASIS | Episode 3: 01/03/2027 to 03/03/2027 |

---

# Part 5. Task 2.3: Recert/DC decisions in the Clinical Manager

**The rule:** each discipline decides Recert or Discharge. The Clinical Manager sees all
decisions in Case Conference > Recert/DC, also when there is no Case Conference form.

**Deploy first:** task 2.3, with the migration `20261223150000_recert_decisions`.

| Patient | SOC date | Episode 1 ends | Today is |
|---|---|---|---|
| 23-1 Visit in the window | 11/03/2026 | 01/01/2027 | Day 57 |
| 23-2 Visit just before the window | 11/06/2026 | 01/04/2027 | Day 54 |
| 23-3 No visit to use | 11/13/2026 | 01/11/2027 | Day 47 |
| 23-4 Mixed decisions | 11/03/2026 | 01/01/2027 | Day 57 |
| 23-5 Decision and form | 11/03/2026 | 01/01/2027 | Day 57 |
| 23-6 Decisions in two episodes | 09/04/2026 | 11/02/2026 | Day 117 (day 57 of Episode 2) |
| 23-7 Only a Wound care form | 11/03/2026 | 01/01/2027 | Day 57 |
| 23-8 Form without a decision | 11/03/2026 | 01/01/2027 | Day 57 |
| 23-L01 to 23-L15 Long list | 11/03/2026 | 01/01/2027 | Day 57 |

**What to seed**

- **23-1:** RN. One normal RN visit on 12/30/2026 (in the window). No decision.
- **23-2:** RN. The window is 12/31/2026 to 01/04/2027. One normal RN visit on
  12/30/2026, and **none** in the window. No decision.
- **23-3:** RN. **No** planned RN visit at all. No decision.
- **23-4:** RN, PT and OT. One normal visit on 12/30/2026 for each. One more OT visit on
  12/31/2026. No decision.
- **23-5:** RN. Normal visit on 12/30/2026, then the RN saves Recert with a reason through
  the **real code**. Also a Case Conference form (form 72) of the type `Recert/DC` in the
  same episode.
- **23-6:** RN. Episode 1: decision Recert, and a Recert OASIS on 10/30/2026, completed
  with the **real code**. Episode 2 is 11/03/2026 to 01/01/2027: normal visit on
  12/30/2026, then the RN saves Recert through the **real code**.
- **23-7:** RN. Normal visit on 12/30/2026, then the RN saves Recert through the **real
  code**. The only Case Conference form is of the type `Wound care`.
- **23-8:** RN. A Case Conference form of the type `Recert/DC`. No decision.
- **23-L01 to 23-L15:** use **RN 2**. Normal visit on 12/30/2026, then RN 2 saves Recert
  through the **real code**. They make the list longer than one page.

**What we will check**

| Patient | What we do | Correct result |
|---|---|---|
| 23-1 | RN saves Recert with a reason | The visit becomes the Recert OASIS. The Clinical Manager sees "Recert RN" and the reason |
| 23-2 | RN saves Recert | Nothing is saved (`NO_VISIT_IN_WINDOW`). The RN is asked to move a visit |
| 23-2 | RN moves the visit to 12/31/2026 from that question | Recert is saved, and that visit is the Recert OASIS |
| 23-3 | RN saves Recert | Nothing is saved. The RN is asked to write a physician order |
| 23-4 | RN saves Recert, OT saves Discharge with a date | The patient stays admitted. Only the OT's visits change |
| 23-4 | PT saves Recert | No second Recert OASIS. The Clinical Manager sees "Recert RN, PT" and "Discharge OT" |
| 23-5 | Open Recert/DC | **One** row, not two |
| 23-6 | Open Recert/DC | Two rows, one per episode |
| 23-7 | Open Recert/DC and Wound care | A row in Recert/DC. The form stays in Wound care |
| 23-8 | Open Recert/DC | A row with "Not decided" |
| 23-L | Go to page 2 | 20 rows on page 1, the next ones on page 2, none twice |
| Any | Open the list as RN 1 | Refused (403) |

---

# Part 6. Task 2.4: ROC inside the recert window

**The rule:** the date of the ROC visit decides the form. Before the window: plain ROC.
In the last 5 days: ROC/Recert. After the episode end: refused.

**Deploy first:** tasks 2.1, 2.2, 2.3 and 2.4.

| Patient | SOC date | Episode 1 ends | Today is |
|---|---|---|---|
| 24-1 Move across the window | 11/05/2026 | 01/03/2027 | Day 55 |
| 24-2 Form already started | 11/05/2026 | 01/03/2027 | Day 55 |
| 24-3 ROC not planned yet | 11/03/2026 | 01/01/2027 | Day 57 |
| 24-4 PT does the ROC | 11/02/2026 | 12/31/2026 | Day 58 |
| 24-5 Recert planned before the ROC | 11/03/2026 | 01/01/2027 | Day 57 |
| 24-6 ROC/Recert missed | 11/02/2026 | 12/31/2026 | Day 58 |
| 24-7 OT does the ROC | 11/03/2026 | 01/01/2027 | Day 57 |
| 24-8 ST does the ROC | 11/03/2026 | 01/01/2027 | Day 57 |
| 24-9 Recert done before hospital | 11/02/2026 | 12/31/2026 | Day 58 |

**What to seed**

All of them went to hospital on 12/22/2026 and came home on 12/28/2026, unless the text
says something else. All have only Episode 1, except 24-9. Plan the ROC visits with the
**real code**, so the code chooses the form.

- **24-1:** RN. ROC visit **today** (day 55, one day before the window).
- **24-2:** RN. ROC visit **today**. Its form has some saved answers and is not submitted.
- **24-3:** RN. An ROC order, but **no** ROC visit. We plan it.
- **24-4:** RN and PT. PT ROC visit **today** and one normal RN visit **today**. The RN has
  no decision.
- **24-5:** RN. The RN saved Recert before the hospital stay, so the visit on 12/30/2026
  is a planned Recert OASIS (form 47). Went to hospital 12/26/2026. An ROC order, but
  **no** ROC visit.
- **24-6:** RN and PT, both with the decision Recert. RN ROC visit **today**. PT normal
  visit on 12/30/2026. No other RN visit in the window.
- **24-7:** PT did the SOC and is discharged. OT is active. OT ROC visit **today**.
- **24-8:** ST only. ST ROC visit **today**.
- **24-9:** RN, decision Recert. Recert OASIS on 12/27/2026 (day 56), completed with the
  **real code**, so Episode 2 exists. Went to hospital 12/28/2026, came home 12/29/2026.
  RN ROC visit **today**.

**What we will check**

| Patient | What we do | Correct result |
|---|---|---|
| 24-1 | Open today's visit | Plain ROC (form 6) |
| 24-1 | Move it to 12/31/2026, then back to today | ROC/Recert (form 10), then plain ROC again |
| 24-2 | Move it to 12/31/2026 | Refused (409). Nothing changes |
| 24-3 | Plan the ROC for 01/02/2027 | Refused (`ROC_AFTER_EPISODE_END`) |
| 24-3 | Plan it for 12/30/2026 | ROC/Recert (form 10) |
| 24-4 | Open the PT visit | ROC/Recert (form 11) |
| 24-4 | RN saves Recert | `ALREADY_PLOTTED`. The PT visit does not change |
| 24-5 | Plan the ROC for 12/31/2026 | ROC/Recert (form 10). The visit on 12/30/2026 is a normal visit again |
| 24-6 | Mark the RN visit as missed | The PT visit on 12/30/2026 becomes the Recert OASIS (form 48) |
| 24-7 | OT opens and completes the visit | Form 12. Episode 2: 01/02/2027 to 03/02/2027, only once |
| 24-8 | ST opens and completes the visit | Form 13. Episode 2: 01/02/2027 to 03/02/2027, only once |
| 24-9 | Open today's visit | Plain ROC (form 6), because the recert is already done |

---

# Part 7. Task 2.5: missed ROC, discharge and new chart

**The rule:** the patient went to hospital and had no ROC visit before the episode ended.
The next day a job discharges the patient and gives the non-visit forms.

**Deploy first:** tasks 2.1, 2.2, 2.4 and 2.5.

**The job works on all patients**, so other mock patients can be discharged too. Do this:

1. Set `MISSED_ROC_DISCHARGE_FROM` to **yesterday** (12/28/2026 in the example). Then older
   episodes are left alone.
2. Run the dry run and read it. 25-1, 25-2, 25-3 and 25-4 must be in it. 25-5 to 25-8 must
   not.
3. If there are other patients in it, send us the list before you go on. Other people may
   be testing with them.
4. Run the job **twice**. The second run must add nothing.
5. Let it run the next night too, for 25-5. Then remove the date, so the job does nothing
   again until go-live.

| Patient | SOC date | Episode 1 ends | Today is |
|---|---|---|---|
| 25-1 RN, PT and OT | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-2 PT and ST | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-3 RN, HHA and MSW | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-4 RN, PT already discharged | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-5 Episode ends today | 10/31/2026 | 12/29/2026 | Day 60 |
| 25-6 ROC on the last day | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-7 Recert was done | 10/30/2026 | 12/28/2026 | Day 61 |
| 25-8 Ended before the start date | 10/29/2026 | 12/27/2026 | Day 62 |

**What to seed**

All of them went to hospital on 12/20/2026 and have an ROC order, unless the text says
something else. No Episode 2, except 25-7. Do not add the discharge or the forms: the job
must do it.

- **25-1:** RN, PT and OT. An RN ROC visit on 12/27/2026 that was not done. Normal visits
  planned on 12/30/2026 (PT) and 12/31/2026 (OT).
- **25-2:** PT and ST. A PT ROC visit on 12/27/2026 that was not done.
- **25-3:** RN, HHA and MSW. An RN ROC visit on 12/27/2026 that was not done.
- **25-4:** RN and PT. The PT was discharged on 12/10/2026. An RN ROC visit on 12/27/2026
  that was not done.
- **25-5:** RN. No ROC visit was done.
- **25-6:** RN. The ROC visit took place on 12/28/2026, but its note is **not finished**.
- **25-7:** RN, decision Recert. Recert OASIS on 12/24/2026 (day 56), completed with the
  **real code**, so Episode 2 exists. Went to hospital 12/26/2026. No ROC visit was done.
- **25-8:** RN. No ROC visit was done.

**What we will check, after the job**

| Patient | Correct result |
|---|---|
| 25-1 | Discharged on 12/28/2026. Open visits cancelled. RN gets form 14, PT form 19, OT form 20 |
| 25-2 | Discharged on 12/28/2026. PT gets form 15, ST form 21 |
| 25-3 | Discharged on 12/28/2026. RN gets form 14, MSW form 22, HHA nothing |
| 25-4 | Discharged on 12/28/2026. RN gets form 14, PT nothing |
| 25-5 | Nothing today. Discharged on 12/29/2026 when the job runs tomorrow |
| 25-6 | Nothing |
| 25-7 | Nothing, because Episode 2 exists |
| 25-8 | Nothing, because the episode ended before the start date |
| All forms | In Pending Documentation without a visit, counted once. They open and can be submitted |
| 25-1, last | We send new orders in Intake: a new SOC in **Chart 2, Episode 1**. Chart 1 does not change |

---

# Part 8. Task 2.6: LUPA threshold per period

**The rule:** each 30-day period has its own minimum number of visits (threshold). With
fewer visits, the app shows a warning. This is only for Medicare patients.

**Deploy first:** tasks 2.1 and 2.6.

## Test thresholds

The real numbers are not ready. They need the CMS file and the client's document. So
please add these **made-up test rows**:

| Year | Group code | Threshold |
|---|---|---|
| 2026 | `TEST1` | 4 |
| 2026 | `TEST2` | 2 |
| 2027 | `TEST1` | 4 |
| 2027 | `TEST2` | 3 |

- Insert them in the seed. Do not load them with the CMS import script.
- For these patients only, the first period has the group `TEST1` and the second has
  `TEST2`. Give the group by hand, because the code that calculates it is not ready.
- Do not give `TEST1` or `TEST2` to any other patient, and never return them as a default.
- Do not send claims for these patients.

## The patients

| Patient | SOC date | First period ends | Episode 1 ends | Today is |
|---|---|---|---|---|
| 26-1 Too few visits | 12/10/2026 | 01/08/2027 | 02/07/2027 | Day 20 |
| 26-2 Enough visits | 12/05/2026 | 01/03/2027 | 02/02/2027 | Day 25 |
| 26-3 Not Medicare | 12/10/2026 | 01/08/2027 | 02/07/2027 | Day 20 |
| 26-4 OASIS not finished | 12/25/2026 | 01/23/2027 | 02/22/2027 | Day 5 |
| 26-5 Visits that do not count | 12/10/2026 | 01/08/2027 | 02/07/2027 | Day 20 |
| 26-6 Day 30 and day 31 | 12/05/2026 | 01/03/2027 | 02/02/2027 | Day 25 |
| 26-7 No threshold in the table | 12/10/2026 | 01/08/2027 | 02/07/2027 | Day 20 |
| 26-8 Has an older chart | 12/10/2026 | 01/08/2027 | 02/07/2027 | Day 20 |
| 26-9 Period over New Year | 11/15/2026 | 12/14/2026 | 01/13/2027 | Day 45 |

**What to seed**

Add **only** these visits, because we check the exact counts. All are RN visits. The SOC
visit counts too.

| Patient | Completed visits | Planned visits | Also |
|---|---|---|---|
| 26-1 | 12/10, 12/17 | 01/05, 01/12, 01/19, 01/26 | |
| 26-2 | 12/05, 12/11, 12/18 | 12/30, 01/02 | No visit in the second period |
| 26-3 | 12/10, 12/17 | 01/05, 01/12, 01/19, 01/26 | Primary insurance is Medicaid |
| 26-4 | 12/25 | 01/05 | The SOC OASIS is not submitted |
| 26-5 | 12/10, 12/17 | 01/05 | One missed visit on 12/19, one cancelled visit on 12/22, one form without a visit |
| 26-6 | 12/05, 12/12 | 12/30, 01/03, 01/04, 01/06 | 01/03 is day 30, 01/04 is day 31 |
| 26-7 | 12/10, 12/17 | 01/05 | Both periods have the group `TEST9`, which is not in the table |
| 26-8 | 12/10, 12/17 | 01/05 | This is **Chart 2**. Chart 1: SOC 10/20/2026, discharged 12/09/2026, and one old visit on 12/12/2026 that was never closed |
| 26-9 | 11/15, 12/16 | 01/05 | |

**What we will check**

| Patient | First period | Second period |
|---|---|---|
| 26-1 | 3 of 4: warning | 3 of 3: no warning |
| 26-2 | 5 of 4: no warning | 0 visits: no warning |
| 26-3 | 3 visits, no threshold, no warning | 3 visits, no threshold, no warning |
| 26-4 | 2 visits, no threshold (`OASIS_NOT_FINISHED`) | 0 visits: no warning |
| 26-5 | 3 of 4: warning. The missed, cancelled and no-visit ones do not count | 0 visits: no warning |
| 26-6 | 4 of 4: no warning | 2 of 3: warning |
| 26-7 | 3 visits, no threshold (`NO_TABLE`) | 0 visits: no warning |
| 26-8 | 3 of 4: warning. The Chart 1 visit does not count | 0 visits: no warning |
| 26-9 | 1 of 4, but the period is over: no warning | 2 of 3: warning. It uses the 2027 number, not 2026 |

We look at the warning in Manage Frequency, Edit Frequencies, Add a New Discipline and
the Patient Calendar.

---

# Part 9. Patients for the other flows

Use these to test the normal work of all the apps. Use the new staff only.

| Patient | What to seed | What we can test |
|---|---|---|
| F-1 Normal patient | SOC 12/10/2026. RN, PT, OT and HHA. One visit today for each, and visits in the next 2 weeks. Medications, vital signs, lab results. **Patient app login** | Start visit, submit, reschedule, missed visit, calendar, map, patient app |
| F-2 Assistants | SOC 12/20/2026. RN with LVN 1, PT with PTA 1, OT with COTA 1. LVN and PTA visits today. An RN supervisory visit is due. **Patient app login** | Assistant visits, supervisory note, chat |
| F-3 New referral | In Referral, not in Intake yet | Referral to Intake |
| F-4 In Intake | Some Intake data is missing | Finish Intake, send to the Scheduler |
| F-5 To be scheduled | In the Scheduler, no clinician yet | Assign a clinician, visit request, accept and reject |
| F-6 SOC today | Admitted, SOC visit today for RN 1. No finished visit yet | SOC visit, Manage Frequency, first episode |
| F-7 Notes in QA | One note waiting for QA 1, one sent back to RN 1 for correction, one waiting for Coder 1 | QA, correction and coding |
| F-8 Late notes | One note over its deadline, one due today | Late and Today's Documentation, notifications |
| F-9 Authorization | Insurance that needs authorization. One request waiting, one denied, one that ends in 5 days | Authorization lists, Billing |
| F-10 Finished patient | Discharged, all notes finished and coded | Claims, old chart, a new referral for the same patient |

Also add for the new staff only:

- 2 visit requests for RN 1 and 1 for PT 1.
- 3 notifications and 2 alerts for RN 1.
- 1 new chat group with the new staff. Do not add them to existing groups.

---

# Part 10. What to send back to us

1. That there is no real patient on the server.
2. The address (URL) of each app.
3. The logins and passwords, **privately**.
4. A list with the name, patient id and MRN of every test patient.
5. The day the script ran, and the command to run it again.
6. The output of the 2.5 dry run and of all the runs.
7. Which tasks (2.1 to 2.6) are deployed.
8. Everything in this file that you could not do, and why.
9. Why existing test patients have an Episode 2 without a completed recert. We saw 6 of
   them on 12/28/2026. Is it only seed data, or does the code create it too early?
