# Discharge and recert: which form each last visit gets (tasks 18 and 19)

Backend spec for `Symmetry-Application-BE`, branch `vinod-dev`. Written 2 Jan 2027 by
the EMR frontend team, from the client calls of 21 and 28 December 2026.

This file covers **both tasks** and **replaces** `last-visit-recert-dc-backend-spec.md`
(task 19 only). If work from that file has started, keep it and change only what is
different here. Section 12 lists the differences.

## 1. Goal

**Task 19.** The last visit of every discipline starts as a **discharge**. When the
clinician chooses Recert, it becomes the Recert OASIS, a reassessment or a regular visit.

**Task 18.** Only **one** clinician does the **Discharge OASIS**: the last RN, PT, OT or
ST on the case. The others do a regular discharge visit. When anything changes, the
backend checks again and swaps the forms.

| Situation | RN's last visit | PT's last visit |
|---|---|---|
| Nobody has decided yet | Discharge note | Discharge note |
| Both discharge. PT on the 26th, RN on the 28th | **Discharge OASIS** | Discharge note |
| Then the RN's visit moves to the 25th | Discharge note | **Discharge OASIS** |
| Both on the 28th. PT at 10:00, RN at 16:00 | **Discharge OASIS** | Discharge note |
| RN discharges, PT recerts | Discharge note | **Recert OASIS** |
| Both recert | **Recert OASIS** | Reassessment or regular visit |
| RN discharges, PT has not decided | Discharge note | Discharge note |

It must never matter **who clicked first**. Only the decisions and the visit times count.

## 2. How to work

1. The code references come from a **25 July 2026 copy** of the backend. The real code is
   newer: the `RecertDecision` table, one Recert OASIS per episode and its re-check were
   added on 23 December (`recert-backend-handover.md`). Use the references to find the
   right place, not as facts.
2. Read today's code first. Change only what is still wrong, and report the rest as
   already correct.
3. If the code contradicts this file, ask instead of guessing.
4. Extend the 23 December work. Do not rebuild it, and do not keep two re-checks.
5. Keep existing API fields and response shapes. This file only **adds** fields.
6. Find forms and visit types by **form id**, never by name.
7. Dates are the clinic's wall-clock time in UTC fields. Use UTC methods, never `setDate`
   or `setHours`.
8. Task 2.1 (episode dates) comes first, because the recert window needs the episode end.

**The backend developer does these, not the AI agent:** run migrations on any shared
server, and run the script of section 9 with `--apply` after reading its dry run.

## 3. Forms

All forms already exist. Do not create new ones.

| Visit | RN | PT | OT | ST |
|---|---|---|---|---|
| Regular visit | 36 | 37 | 38 | 39 |
| Reassessment | none | 41 | 42 | 40 |
| Discharge note (regular discharge) | 43 | 44 | 45 | 46 |
| Recert OASIS | 47 | 48 | 49 | 50 |
| Discharge OASIS | 55 | 56 | 57 | 58 |

- The visit type is the form's `visit_type_id`.
- Forms 43 to 46 already contain the discharge summary. Do not add a second form for it.
- Nursing has no reassessment form, so an RN visit becomes a regular visit.
- LVN counts as RN, PTA as PT, COTA and OTA as OT.
- **MSW, HHA and RD** cannot do an OASIS. Their visits never change here, and they never
  stop an RN, PT, OT or ST from being the last one.

## 4. What the July copy does wrong

We ran the real functions of the July copy on made-up visits. 3 of 13 cases were right.

| # | Case | July copy | Must be |
|---|---|---|---|
| A | PT 26th, RN 28th, PT decides first | RN has the OASIS | Correct |
| B | After A, the RN moves to the 25th | No swap | PT has the OASIS |
| C | PT 26th, RN 28th, **RN decides first** | PT has the OASIS | RN has it |
| D | Same day, PT 10:00, RN 14:00, RN decides first | PT has the OASIS | RN has it |
| E | Same day, PT decides first | RN has the OASIS | Correct |
| F | After E, the RN moves to 08:00 | No swap | PT has the OASIS |
| G | PT recerts, then RN discharges | Nobody has the OASIS | Correct |
| H | PT recerts and **finished** its visits, then RN discharges | RN has the OASIS | Nobody |
| I | Both discharge, then PT changes to Recert | RN keeps the OASIS | Nobody |
| J | As A, but an MSW visit is still open | **Nobody** has the OASIS | RN has it |
| K | All PT visits are cancelled, RN discharges | **Nobody** has the OASIS | RN has it |
| L | RN and PT recert | Both have the Recert OASIS | RN only (likely fixed on 23 Dec) |
| M | New frequency | Last visit is regular | Discharge note |

**Causes:**

- `resolveEpisodeEnd`, `resolveEpisodeEndForVisit`: pick the form once, at the click.
  They look at who still has open visits, not at decisions or times.
- `countOtherActiveDisciplines`: counts MSW, HHA, RD and cancelled visits as active. It
  calls a discipline finished when it has an open discharge visit. With task 19 **every**
  discipline has one by default, so this would break completely.
- `createAllRegularVisitsFromPoc`: creates every visit as a regular visit.
- `update`: does not look at the other disciplines when a visit moves.

## 5. The rule

Write **one pure function** with no database calls. It gets one patient's episode and
returns what to change. A second function, for example `syncLastVisitTypes(ptId, chartId,
episodeNo)`, loads the data, calls it and saves the result. No other code may pick these
forms.

The code below was tested with the cases of section 4 and about 600,000 random ones. You may
use it as it is, or write your own with the same results.

```ts
type Group = 'RN' | 'PT' | 'OT' | 'ST';
type Kind = 'REGULAR' | 'REASSESSMENT' | 'DISCHARGE_NOTE' | 'DISCHARGE_OASIS' | 'RECERT_OASIS' | 'OTHER';

interface PlanVisit {
  visitId: number;
  start: Date;
  end: Date;
  kind: Kind;               // OTHER: SOC, ROC or evaluation
  status: 'OPEN' | 'DONE';  // missed, cancelled and held visits are left out
  locked: boolean;          // started, has saved answers, or its type was chosen by hand
  reassessmentDue: boolean; // always false for RN
}

interface PlanDiscipline {
  group: Group;
  onCase: boolean;
  decision: 'RECERT' | 'DISCHARGE' | null;
  visits: PlanVisit[];      // supervisory and PRN visits are left out
}

interface PlanInput {
  disciplines: PlanDiscipline[];
  windowFrom: Date;         // first moment of the recert window
  windowEnd: Date;          // first moment AFTER the window's last day
  starting?: Group;         // a clinician is starting this discipline's last visit now
}

const ORDER: Group[] = ['RN', 'PT', 'OT', 'ST'];

function planLastVisitTypes(input: PlanInput): {
  changes: { visitId: number; from: Kind; to: Kind }[];
  issues: string[];
} {
  const issues: string[] = [];
  const list = [...input.disciplines].sort((a, b) => ORDER.indexOf(a.group) - ORDER.indexOf(b.group));
  const later = (a: PlanVisit, b: PlanVisit) => +a.start - +b.start || +a.end - +b.end;
  const open = (d: PlanDiscipline) =>
    d.visits.filter((v) => v.status === 'OPEN').sort((a, b) => later(a, b) || a.visitId - b.visitId);
  const last = (d: PlanDiscipline) => open(d).at(-1);
  const all = list.flatMap((d) => d.visits);
  // An OASIS that is done or started is never taken away or done twice.
  const fixed = (kind: Kind) => all.some((v) => v.kind === kind && (v.status === 'DONE' || v.locked));
  const routine = (v: PlanVisit): Kind => (v.reassessmentDue ? 'REASSESSMENT' : 'REGULAR');
  const decision = (d: PlanDiscipline) =>
    d.decision ?? (d.group === input.starting ? 'DISCHARGE' : null);

  // Recert OASIS: the first discipline that recerts, on its last visit in the window.
  let recertVisit: PlanVisit | undefined;
  const lead = list.find((d) => decision(d) === 'RECERT');
  if (lead && !fixed('RECERT_OASIS')) {
    recertVisit = open(lead)
      .filter((v) => v.start >= input.windowFrom && v.start < input.windowEnd && v.kind !== 'OTHER')
      .at(-1);
    if (recertVisit?.locked) {
      issues.push(`Recert OASIS: visit ${recertVisit.visitId} is already started`);
      recertVisit = undefined;
    }
  }

  // Discharge OASIS: only when everyone on the case discharges, on the very last visit.
  let oasisVisit: PlanVisit | undefined;
  const onCase = list.filter((d) => d.onCase);
  const allDischarge = onCase.length > 0 && onCase.every((d) => decision(d) === 'DISCHARGE');
  if (allDischarge && !fixed('DISCHARGE_OASIS')) {
    for (const d of onCase) {
      const v = last(d);
      // Same start and end: the earlier discipline in ORDER keeps it.
      if (v && v.kind !== 'OTHER' && (!oasisVisit || later(v, oasisVisit) > 0)) oasisVisit = v;
    }
    if (!oasisVisit) issues.push('Discharge OASIS: no open visit left to do it on');
    if (oasisVisit?.locked) {
      issues.push(`Discharge OASIS: visit ${oasisVisit.visitId} is already started`);
      oasisVisit = undefined;
    }
  }
  if (!allDischarge && fixed('DISCHARGE_OASIS')) {
    issues.push('Discharge OASIS is done or started, but not everyone discharges');
  }

  const changes: { visitId: number; from: Kind; to: Kind }[] = [];
  for (const d of list) {
    const lastVisit = last(d);
    for (const v of open(d)) {
      if (v.locked || v.kind === 'OTHER') continue;
      let to: Kind;
      if (v === recertVisit) to = 'RECERT_OASIS';
      else if (v === lastVisit && decision(d) !== 'RECERT') to = v === oasisVisit ? 'DISCHARGE_OASIS' : 'DISCHARGE_NOTE';
      else if (v === lastVisit) to = routine(v);
      else to = v.kind === 'REGULAR' || v.kind === 'REASSESSMENT' ? v.kind : routine(v);
      if (to !== v.kind) changes.push({ visitId: v.visitId, from: v.kind, to });
    }
  }
  return { changes, issues };
}
```

Write `issues` to the log with the patient id and episode. They need a person.

### What the inputs mean

**On the case** (`onCase`). An RN, PT, OT or ST discipline of this episode that:

- has an open or a completed visit in this episode, **or**
- is ordered but has no visits yet. Jackie: the other clinicians are still on the case
  "even if maybe they haven't added their frequency yet" (28 Dec, 1:05:25).

A discipline whose visits were **all** cancelled or missed, with none completed, is not on
the case (question Q2).

**Decision.** From `RecertDecision`, for this episode and discipline. Never guess it from
visit types.

**Locked.** Any of these: `onWay` is true, the visit's form has saved answers, or the type
was chosen by hand (section 7c).

**Reassessment due (PT, OT, ST).** If today's code has a 30-day rule for the
Reassessments list, use the same rule. If not: due when this visit is 30 days or more after
the discipline's latest SOC, ROC, evaluation, reassessment or Recert OASIS, completed or
scheduled.

**Recert window.** Keep today's code: the last 5 days of the episode.

## 6. When to run it

Run `syncLastVisitTypes` in the **same transaction** as the change. Lock per patient, so
two saves at the same time cannot create two OASIS visits.

| Event | Where in the July copy |
|---|---|
| Visits are created from a frequency | `createAllRegularVisitsFromPoc`, once at the end |
| Visits are created another way | `POST /patient-visits`, `discipline.service.ts` `create`, Physician Order `add-with-visits`, a held order is signed |
| A date or **time** changes | `update`, and the move endpoint |
| A visit is missed, cancelled or deleted | `markVisitMissed`, `update`, `remove` |
| Recert or Discharge is saved or changed | `POST /patient-visits/{id}/recert`, `POST /patient-visits/patient/{id}/discharge` |
| The visit type is changed by hand | `update` with `visitType` (section 7c) |
| A last visit is **started** | `update` with `onWay: true`. Run it **before** `onWay` is saved and before the form is assigned, with `starting` set |
| A discharge visit is completed | `update` with `isVisitCompleted: true` (section 7d) |
| A discipline is added to or removed from the case | `discipline.service.ts` |

## 7. Saving the result

### a) Changing a visit safely

- Never change a visit that is completed, missed, cancelled or locked.
- If the visit has a form with **no answers**, change the form together with the visit, as
  the 23 December work does for the Recert OASIS. A visit must never have two forms.
- Create the `Discipline` row for the new visit type if it is missing, as
  `resolveEpisodeEnd` does. Without it no form is assigned at Start Visit.
- An **assistant** (LVN, PTA, COTA) cannot do a discharge, a reassessment or an OASIS.
  Give the visit to the supervising clinician, as the 23 December work does.
- Running it twice must change nothing the second time.

### b) The older Recert / Discharge questions

These are older ways to answer. Today they change visits by themselves, which breaks the
rule. The EMR still calls them, so keep the routes and their responses, and change what
they do:

| Call | EMR screen | Must do |
|---|---|---|
| `PATCH /patient-visits/{id}` with `onWay: true` and `episodeEndType: "DISCHARGE"` | Start Visit, "Do you want to sign the NOM/NOC form?", **Yes** | Assign the NOM/NOC form, as today. Save no decision and change no other visit |
| Same call with `"RECERT"` | Same question, **No** | Assign the normal visit note. Save no decision, change no other visit, create **no** episode |
| Same call without `episodeEndType` | Start Visit | Assign the normal visit note. In the July copy a second-to-last visit gets **no form** here |
| `PATCH /patient-visits/{id}/recert-window-decision` | Start Visit, "Would you like to complete the Recert Form?" | `yes`: save a Recert decision with the same code as `POST /patient-visits/{id}/recert`, with an empty reason. `no`: save nothing |
| `PATCH /patient-visits/{id}/episode-end` and `/episode-end-self` | After a missed visit, "RECERT or Discharge" | `DISCHARGE` and `RECERT`: save the decision with the same code as the dashboard list. `RESUMPTION_OF_CARE`: no change |

- **Remove** from these calls: converting the next visit, cancelling later visits, and
  creating the next episode. Task 2.2 creates the next episode.
- When Recert is not possible (no visit in the window), answer 409 with the same message as
  the dashboard list. The EMR shows it.
- Send `episodeTriggerType: "CALENDAR"` only while the discipline has **no** decision.

### c) Change Visit Type

Start Visit > Change Visit Type sends `PATCH /patient-visits/{id}` with
`{ "pt_id": 1, "visitType": 12 }`. Jackie's example (28 Dec, 1:13:25): the OT chose Recert
and has a visit on the 27th. The RN has a regular discharge on the 28th. During the visit
the OT changes to a discharge. The OT gets the regular discharge, and the **RN's visit
becomes the Discharge OASIS**.

| The clinician picks | Do |
|---|---|
| A discharge type (43–46 or 55–58), on the discipline's **last** visit | Work out the plan with this discipline as Discharge. If it gives the same type: save the Discharge decision, then run the sync |
| The other discharge type than the plan gives | 409, change nothing. Message: `RN has the last visit on 01/28/2027. Choose Occupational Therapy Discharge Visit Note.` or `This is the last visit on the case. Choose OASIS OT Discharge.` |
| A regular visit or reassessment, on the last visit | Save the type and mark it as chosen by hand, so the next sync keeps it. If the discipline's decision was Discharge, remove that decision |
| Anything else | As today |

"Chosen by hand" needs one new boolean on `Patientvisit`, for example
`isVisitTypeChosen`, default `false`. Set it back to `false` when Recert or Discharge is
saved for that discipline, and when the visit moves.

### d) Decision and patient status

- A clinician completes a discharge visit **without** a decision: save a Discharge decision
  for that discipline.
- Set the patient to **Discharged** only when every discipline on the case chose Discharge
  **and** the last discharge visit is completed (or the non-visit discharge is done). The
  July copy does it at the click, days before the visit.
- Keep today's checks for a case with only MSW, HHA or RD left: the warnings in the
  discharge response, and the agency setting that blocks it.
- Remove `countOtherActiveDisciplines` from the choice of form. `markVisitMissed` also uses
  it (`assignDischargeSummaryNonVisit`): use the same "everyone discharges" check there.

### e) Code that breaks when the last visit is a discharge

Up to now a discharge visit meant "the clinician decided". That is no longer true. Search
`src` for the visit type, `DISCHARGE_VISIT_FORM_IDS` and the word `discharge`. Check at
least:

| Place | Problem | Fix |
|---|---|---|
| `createPatientVisitSafe` | Looks for an existing visit by visit type too. When a frequency is saved again, the last visit is now a discharge, so it is not found and a **duplicate** is created | Do not compare the visit type |
| `determineFormToAssign` | After a discharge form it may find no next step and return **no form** | For a regular visit, return the discipline's regular form (36–39) |
| `setTreatmentPause` | Treats a discharge visit as "already decided" | Use the decision |
| `checkRequiresLastVisitScheduling`, `isSecondLastEpisodeVisit` | Count on the last visit being regular | Check them |
| `handleDischargeCompletion` | Marks the discipline's later visits as missed | Correct for a real discharge. Check that it runs only on completion |

## 8. API changes

### a) `visitChanges` in two responses

`POST /patient-visits/{visitId}/recert` and
`POST /patient-visits/patient/{patientId}/discharge`:

```json
{
  "message": "Saved",
  "visitChanges": [
    {
      "visitId": 501,
      "discipline": "RN",
      "date": "2027-01-28T16:00:00",
      "oldVisitType": "Skilled Nursing Discharge Visit Note",
      "newVisitType": "OASIS RN Discharge"
    },
    {
      "visitId": 502,
      "discipline": "PT",
      "date": "2027-01-26T10:00:00",
      "oldVisitType": "OASIS PT Discharge",
      "newVisitType": "Physical Therapy Discharge Visit Note"
    }
  ]
}
```

- List **every** visit this save changed, for all disciplines. Send `[]` when none changed.
- `discipline` is `RN`, `PT`, `OT` or `ST`. `date` is the visit's start, in the same format
  as `recertOasis.date`. The type names are the ones the calendar shows.
- Everything else stays: `recertOasis`, `recertStatus`, `warnings`, and 409
  `NO_VISIT_IN_WINDOW`. On a 409 nothing is saved and no visit changes.

### b) The Recert/DC Decisions list

`GET /patient-visits/clinician/dashboard-summary`, `recerts`:

- **Do not pick these rows by visit type.** Before the decision the last visit is a
  discharge, so the list would become empty.
- List a discipline that is on the case, has no decision for the episode, and whose recert
  window starts within 14 days (`RECERT_LIST_DAYS`).
- **Also list it when it has no open visit left.** Jackie: "they might not have frequency
  set yet" (21 Dec, 24:41). Clicking Recert then asks the clinician to add a visit. Send the
  discipline's latest completed visit as the row's visit. Discharge on such a row sends that
  visit's id, so accept it: save the decision and change no completed visit.
- Add `"needsDecision": true` to these rows. The EMR then lists them whatever the visit
  type is. Do not add it to reassessment and supervisory rows.

### c) The discharge date

`POST /patient-visits/patient/{patientId}/discharge`: refuse a `date` after the end of the
episode with a 400 and the message `The discharge date must be within the episode
(ends 01/14/2027).` The EMR's calendar already stops at that date.

### d) Visit details and calendar

`visitTypeName` in both visit details responses, and the calendar's type name, must be the
visit's **current** type. The EMR now shows it in Visit Details.

## 9. Existing visits

Write a script that runs `syncLastVisitTypes` for the current episode of every admitted
patient, and for the next episode if it exists.

- The default is a **dry run**. It changes nothing and prints visit id, episode,
  discipline, date, old type, new type and reason. No patient names.
- It also prints skipped visits with the reason, and all `issues`.
- `--apply` saves. Only the backend developer uses it.

## 10. Questions for the client

Work with the "until answered" column. Keep each rule in one place, so an answer changes
one line.

| # | Question | Until answered |
|---|---|---|
| Q1 | Two disciplines have their last visit at exactly the same time. Who does the Discharge OASIS? | RN, then PT, OT, ST |
| Q2 | All visits of a discipline were cancelled or missed, and none was done. Is it still on the case? | No |
| Q3 | A discipline did only its evaluation and never chose Recert or DC. Does that stop the Discharge OASIS? | Yes. It stays on the list until somebody decides |
| Q4 | The Discharge OASIS is already started, and then another discipline's visit moves after it. Who does it? | The clinician who started it. Write it to the log |
| Q5 | Everyone discharges, but the last visit is missed or cancelled and the others are already done. Who does the OASIS? | Nobody automatically. Write it to the log. The non-visit Discharge OASIS (14–17) is task 2.5 |
| Q6 | The last visit is day 28 since the last reassessment, and the next one is after day 30. Reassess now? | No, only from day 30 |
| Q7 | Should the last MSW, HHA and RD visits also start as a discharge? | No |
| Q8 | The discharge date is a day without a visit. Should a visit be created or moved there? | No. Keep what today's code does, and use the last open visit for the rule |

## 11. Tests and "done"

**Rule** (the pure function):

1. Every case A to M of section 4 gives the "must be" result.
2. Every row of the table in section 1.
3. No decision: the last RN, PT, OT and ST visits are discharge notes, the others regular.
4. The order of the clicks never changes the result.
5. RN discharges, PT has not decided: no Discharge OASIS, and the patient is not Discharged.
6. Three disciplines discharge on one day: the latest time has the OASIS.
7. The RN discharges. The OT recerts on the 27th, then changes to a discharge: the RN's
   visit on the 28th becomes the Discharge OASIS.
8. RN recerts after PT: the RN has the Recert OASIS. The PT visit is a reassessment at 30
   days and a regular visit at 29 days, never a discharge.
9. The lead changes to Discharge: the next recerting discipline gets the Recert OASIS.
10. A visit is added after the last one: the new one is a discharge, the old one regular.
11. The last visit is missed or cancelled: the one before it becomes the last one.
12. A started visit, or one with answers, never changes.
13. LVN counts as RN, PTA as PT, COTA as OT. MSW, HHA, RD, supervisory and PRN visits never
    change.
14. Never two Discharge OASIS or two Recert OASIS in one episode. Never a new Discharge
    OASIS while somebody recerts.
15. A second run changes nothing.
16. A SOC, ROC or evaluation becomes the discipline's last visit: that visit never changes,
    and an older discharge visit before it becomes regular again.

**Service and API:**

17. Moving a visit by date, and by time only, swaps the forms in the same request.
18. Saving the same frequency twice creates no duplicate last visit.
19. NOM/NOC **No** assigns the visit note, changes no other visit and creates no episode.
    **Yes** assigns the NOM/NOC form.
20. Change Visit Type: the OT example of 7c works. The wrong discharge type gives a 409.
21. A last visit changed by hand to regular stays regular after the next sync.
22. `visitChanges` lists every changed visit, and is `[]` when none changed.
23. The list shows an undecided patient whose last visit is a discharge, and one with no
    visit left. The row goes after the decision.
24. Two saves at the same time create only one OASIS.
25. The patient becomes Discharged on completion of the last discharge visit, not before.
26. The script's dry run writes nothing.

**Report back:**

1. For sections 5 to 9: changed or already correct, with the file names.
2. Every place from 7e you found, and what you did with it.
3. The 30-day rule you used, and where it is.
4. The migration for the new column (not run on a shared server).
5. The dry run: changes per old and new type, skipped visits and issues.
6. One real response with `visitChanges` for Recert and one for Discharge (test patient).
7. Anything that contradicts this file.

## 12. Frontend, and what changed since the old file

**The EMR frontend is done** (2 Jan 2027). It works with today's backend too.

- Visit Details (from the calendar, the dashboard and the patient chart) shows the visit's
  real type. It reloads after every change saved in the EMR, and every 30 seconds.
- The calendar, Today's Visits and the patient's Schedule already reload by themselves.
- After Recert or Discharge, the popup lists `visitChanges`.
- The NOM/NOC question has **No** instead of "Cancel", because it never cancelled. It still
  sends `RECERT`. Start Visit no longer sends an empty `episodeEndType`, which the server
  refused.
- The discharge date cannot be after the episode end.
- The list accepts rows with `needsDecision`.

Deploy this EMR version before or together with the backend. Older versions hide
Recert/DC rows whose visit is a discharge.

**New compared with `last-visit-recert-dc-backend-spec.md`:** the Discharge OASIS rule
(task 18), the older questions (7b), Change Visit Type (7c), patient status (7d), rows
without an open visit and `needsDecision` (8b), and the discharge date check (8c).

**Out of scope:** creating the next episode (task 2.2), the non-visit discharge forms (task
2.5), and changing the form from inside an open form. When that is built, it must call the
code of 7c.
