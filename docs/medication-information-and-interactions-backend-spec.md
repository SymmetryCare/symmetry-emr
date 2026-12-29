# Medication information and drug interactions (backend spec)

Written 29 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.
Covers tasks 8.1, 8.2 and 8.3.

## Do not start yet

**The drug database is not chosen.** Jackie decides. Start when you have all three:

1. The name of the database, and a signed licence or a trial.
2. Its API documentation and test keys.
3. A yes from Jackie on what may be sent to it (see Privacy).

Until then the backend does not change. The app is already built and works with
today's backend: the new popups say "not available yet", and Drug Interactions shows
today's duplicate and allergy results.

If you are an AI agent and the database name is not written here, stop and ask:

> **Chosen database:** _not decided_

This file describes **the answers the app needs**. They are the same whichever
database is chosen. How to call the database comes from its own documentation.

## Goal

| Where in the app | What it needs from the backend |
|---|---|
| The "i" next to a medication (Plan of Care and chart) | An information sheet to teach the patient from: what it is for, brand names, when to talk to a doctor, and the source (item 2) |
| The medication details popup (Plan of Care and chart) | Classification and teaching text (item 2) |
| Check for Drug Interactions | Every active medication and allergy checked against each other, with severity, how and why, risks and management (item 3) |

## How to work

1. Do the items in order, with one commit or pull request per item.
2. We do not have your current code for `/patient-medications`. Read it first. If it
   contradicts this file, stop and ask.
3. Only add fields. Do not rename or remove any: the EMR, QA Coordinator and QA
   Manager apps all use these endpoints.
4. Use the project's existing patterns for modules, guards, errors and tests. Use the
   same access rules as `GET /patient-medications`.
5. Put all calls to the database behind **one service**, so changing the vendor later
   changes one place.
6. **Never write drug facts yourself**, and never fill a gap with AI text. Every
   classification, teaching text and interaction comes from the licensed database.

**The backend developer does these steps, not the AI agent:** put the keys on the
servers, run `prisma migrate deploy` after a backup, and run item 1's script with
`--apply` after reading the dry run.

**Do this first:** `medication-dose-type-backend-spec.md`. It saves `rxcui` (the public
id of a medication) on each patient medication, and item 1 needs it.

## 1. Link each medication to the database

Add two columns to the patient's medication. Both can be null.

| Column | Meaning |
|---|---|
| `drugDatabaseId` | The medication's id in the chosen database |
| `drugDatabaseName` | Which database the id belongs to |

- **Find the id from `rxcui`** when a medication is added. If the database cannot
  search by `rxcui`, stop and ask.
- **No `rxcui`, or no exact match:** leave both null. Never pick the closest name. A
  wrong match shows the wrong warnings.
- Saving a medication must not fail or wait when the database is down. Save it, and
  find the id later.
- Never change the name, dose or any text the clinician entered.
- **Allergies** need an id too. Link them the same way: exact matches only.

**Script for medications and allergies already saved:** a dry run by default. It prints
how many were matched and lists those that were not. It writes only with `--apply`, and
only these two columns. Running it twice changes nothing. It must not touch `updatedAt`,
`orderDueAt` or `pocStatus`, because those ask for new physician orders.

## 2. `GET /patient-medications/:id/information` (new)

One answer for both popups. It works for active, on hold and discontinued medications.

```json
{
  "status": "available",
  "brandNames": ["Brand A", "Brand B"],
  "classification": "Text from the database",
  "teaching": "Text from the database",
  "boxedWarning": null,
  "imageUrl": null,
  "sections": [
    { "title": "What is this medicine used for?", "text": "..." },
    { "title": "Common side effects", "text": "..." },
    { "title": "When to talk to a doctor", "text": "..." }
  ],
  "source": {
    "name": "Name of the database",
    "updatedAt": "2026-12-05",
    "disclaimer": "Text the licence asks us to show, or null"
  }
}
```

| Case | Answer |
|---|---|
| The database has information | 200, `status: "available"` |
| The medication has no `drugDatabaseId`, or the database has nothing on it | 200, `status: "not_found"` |
| The database is not set up, or did not answer | 200, `status: "unavailable"` |
| No medication with this id | 404 |

Only `status` is needed for the last two statuses.

- **`sections`:** send them in the order to show. The app shows every title and text as
  it is. Include use, common side effects, serious side effects and when to talk to a
  doctor, when the database has them. Leave out empty ones.
- **`classification`:** the therapeutic class. **`teaching`:** a short text for teaching
  the patient. Null when the database has none.
- **`boxedWarning`:** the FDA boxed warning. The app shows it in a red box at the top.
- **`imageUrl`:** only if the licence includes pictures. The client does not need them.
  It must be `https` and allow our web app to load it (CORS).
- Send plain text, with line breaks. No HTML.
- Do not change the text. You may keep a copy only if the licence allows it.

## 3. `GET /patient-medications/interactions`

Today it returns a plain list with duplicate therapy and allergy matches. **That answer
must stay exactly the same when `details` is not sent**, because the released apps read it.

The new app sends `?patientId=&includeAllergies=true&details=true`. Then return:

```json
{
  "status": "complete",
  "checkedAt": "2026-12-29T14:05:00.000Z",
  "source": { "name": "Name of the database" },
  "message": null,
  "notChecked": [],
  "interactions": [
    {
      "type": "drug_drug",
      "severity": "moderate",
      "title": "Drug interaction",
      "drugA": "Drug A 10 mg",
      "drugB": "Drug B 81 mg",
      "label": "One short line, shown while it is closed",
      "detail": null,
      "mechanism": "How and why they interact",
      "effects": "The risks",
      "management": "What to do",
      "evidence": "Text, or null",
      "source": null
    }
  ]
}
```

`checkedAt` is the clinic's own time written with a `Z`, like visit times. The app does
not convert it.

### Status: the most important part

**"Nothing found" must never be shown when something was not checked.** That is a
patient safety problem.

| `status` | When | The app shows |
|---|---|---|
| `complete` | Every medication and allergy was checked | The results, or "No interactions found." |
| `incomplete` | Some could not be checked | An orange warning, the names in `notChecked`, and the results |
| `unavailable` | The database is not set up, or did not answer | A red warning. Still send today's duplicate and allergy matches in `interactions` |

- `notChecked` is a list of names: every medication or allergy without a
  `drugDatabaseId`, or that the database refused.
- If the database answers for only part of the list, that is `incomplete`.
- `message` is an optional sentence for the clinician. No technical text.
- A database error is **200 with `unavailable`**, not a 500. Stop waiting after about
  10 seconds.

### What to check

- All of the patient's active medications, with each other and with the recorded
  allergies. Include medications on hold (see Q3). Leave out discontinued ones.
- Vitamins, supplements and over-the-counter medications count too.
- **Keep today's duplicate and allergy check** and add the database's results. When both
  find the same pair for the same reason, send it once, with the database's text.
- Send each pair once, not A with B and also B with A.

### Type and severity

| `type` | Shown under |
|---|---|
| `duplicate_therapy` | Duplicate Therapy |
| `allergy` | Allergy. `drugB` is null |
| `drug_drug`, `drug_food`, `drug_alcohol`, `drug_disease` | The heading of its severity |

`severity` is `contraindicated`, `severe`, `moderate` or `minor`. Each database has its
own words, so keep the translation in **one code file** and have Jackie approve it.

- A word you cannot translate: send `severity: null`. The app shows it under "Other
  Interactions".
- **Never leave out a result**, whatever its severity.
- Send food, alcohol and disease results only if the licence includes them.

### Keep a record of each check

Jackie's document asks for a history. Save one row for each check made with
`details=true`: patient, user, time, status, the medication and allergy ids checked, the
database's name and version, and the results. Only add rows. Never change or delete them.

## Privacy

- **Send the database only medication and allergy ids.** Never the patient's name, date
  of birth, record number, address or our patient id.
- If a check needs more (age, weight, kidney function), stop and ask. Jackie's document
  requires a signed BAA before any patient information is sent.
- Keys stay in the server's settings, never in the code or the app.
- Do not write medication lists or the database's answers to the server logs.

## Tests

Use a fake database with made-up drugs. No real patient data and no real calls.

1. Link: an exact match saves the id. No `rxcui`, no match, or two matches leave it null.
   A database that is down does not stop a medication from being saved.
2. Script: the dry run writes nothing. `--apply` twice changes nothing the second time,
   and `updatedAt` and `orderDueAt` stay the same.
3. Information: each line of the table in item 2, and a patient the user may not see.
4. Interactions without `details`: exactly today's answer.
5. With `details`: one test for each status. One medication without an id gives
   `incomplete` with its name. A timeout and an error give `unavailable`, and the
   duplicate and allergy matches are still there.
6. No interactions and everything checked: `complete` with an empty list.
7. The same pair from both checks is sent once. An unknown severity is sent, not dropped.
8. What is sent to the database has ids only.
9. With the real test account: a known severe pair, a duplicate, an allergy and a
   supplement. A clinician confirms the results.

## Not part of this

- Editing medications in the chart. The chart's popup is view only until Jackie decides.
- Marking an alert as reviewed or overridden, and recording that the physician was told.
- Filling in OASIS M2001, M2003 or M2005. Jackie's document says these come from the
  clinician, not from alerts.
- Checking automatically after every change. The check runs when the popup opens.
- Dose limits, and kidney or liver checks.

## Choosing the database

From Jackie's document, *Medication Database Integration - Developer Reference*:

- **Look at first:** First Databank (FDB) MedKnowledge, and Medi-Span.
- **Alternative:** DrugBank Clinical API.
- All three need a commercial licence and a quote.
- **Free public sources are not enough on their own.** The free interaction check from
  the National Library of Medicine closed in January 2024.

Ask each vendor:

1. What does it cost, and is it per user, per patient or per agency?
2. Are teaching sheets, classification, interactions and allergies all included, or sold
   separately?
3. Can we look up a medication and an allergy by RxCUI?
4. Does it cover supplements and over-the-counter medications?
5. Is there a test account, and what uptime is promised?
6. How often is it updated, and may we keep a copy?
7. What text or logo must we show?
8. Does any check need patient information, and will they sign a BAA?

## Questions for Jackie

| # | Question | Until answered |
|---|---|---|
| Q1 | Which database? | **Do not start** |
| Q2 | May medications be edited in the chart? | View only |
| Q3 | Should medications on hold be checked? | Yes |
| Q4 | Is the translation of severity words right? | Do not release item 3 |

## Release order

1. Item 1 with its script, then item 2, then item 3.
2. The app can be released before or after. It follows the field names in this file, so
   tell us if you change any.
3. Until item 3 is ready, ignore `details` and keep returning today's plain list. The app
   then shows its note that this is not a drug-drug interaction check.
4. **Do not return the new answer before the database works.** Its `complete` tells the
   clinician that a real interaction check was done.

## Report back

- What did today's `/patient-medications/interactions` check, and did it include
  medications on hold?
- How many medications and allergies were matched, and which were not?
- Any field name that differs from this file.
- How the vendor's severity words were translated.
- Example answers for each status of items 2 and 3, with test data only.
