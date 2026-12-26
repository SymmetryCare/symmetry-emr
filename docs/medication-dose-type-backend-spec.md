# Medication list and dose types (backend spec)

Written 26 Dec 2026 by the EMR frontend team, for the backend developer and their
AI agent. Repo: `Symmetry-Application-BE` (NestJS + Prisma), branch `vinod-dev`.

## Goal

In **Plan of Care > Medications > Add Medications**, the client wants the Dose field
split in two: a small box for the amount, and a dropdown next to it for the dose
type (tablet, capsule, puff and so on). The dropdown shows **only the dose types of
the medication that was picked**.

| Medication picked | Dropdown shows |
|---|---|
| lisinopril 10 mg Oral Tablet | tablet |
| albuterol Metered Dose Inhaler | puff |
| furosemide 40 mg in 5 mL Oral Solution | mL, mg |
| insulin glargine 300 units/mL Pen Injector | units, mL |

**Today:** there is no medication database. `GET /drugs/search` returns only names
already used in the agency, and a medication's `dose` is one free text. So the
backend needs four things:

1. A medication list, loaded from a free public file.
2. The dose types of each medication.
3. `GET /drugs/search` returning medications with their dose types.
4. The amount and dose type saved on the patient's medication.

The client also asked to rename the **Discontinued** option to **Discontinue**. That
is a label in the app. **The backend does not change for it:** keep the status value
`discontinued` and every existing path.

## How to work

1. Do the items in order, with one commit or pull request per item.
2. This spec was written from the app's code. We do not have the current backend code
   for `/drugs/search` or `/patient-medications` (the Plan of Care code is in
   `src/modules/clinical/plan-of-care`). Read that code first. If it
   contradicts this file, or a medication database already exists, stop and ask.
3. Only add fields. Do not rename or remove any: the EMR, QA Coordinator and QA
   Manager apps all use these endpoints.
4. Use the project's existing patterns for modules, guards, errors and tests.

**The backend developer does these steps, not the AI agent:**

- Download the medication file (item 1).
- Run `prisma migrate deploy` on a server, after a backup.
- Run the import with `--apply` on a server, after reading the dry run.

## 1. The medication list

**Source: RxTerms**, from the U.S. National Library of Medicine. It is made for
entering medications, is free with no license, and is updated every month.

- Page and column list: https://lhncbc.nlm.nih.gov/MOR/RxTerms/
- December 2026 file: https://data.lhncbc.nlm.nih.gov/public/rxterms/release/RxTerms202612.zip
- Terms: https://lhncbc.nlm.nih.gov/RxNav/TermsofService.html. They ask every product
  that uses the data to include a short statement (the text is on that page), and do not
  allow using the NLM name or logo with the app in any other way. Put the statement in
  the README and tell us, so we can show it in the app.

**Load the file into our own database. Do not call the NLM website while a clinician
types.** Search stays fast, works when their site is down, and nothing typed in a
patient's chart leaves our system.

### Table

Suggested name `DrugProduct`. Follow the naming in `schema.prisma`.

| Column | From the file | Notes |
|---|---|---|
| `rxcui` (primary key, text) | `RXCUI` | The public id of the medication |
| `name` | `PSN`, or `FULL_NAME` when `PSN` is empty | Shown to the clinician. See below |
| `displayName` | `DISPLAY_NAME` | For search |
| `synonyms` | `DISPLAY_NAME_SYNONYM` | For search, for example "NTG; TNG" |
| `brandName` | `BRAND_NAME` | For search |
| `fullName` | `FULL_NAME` | Needed for item 2 |
| `genericRxcui` | `GENERIC_RXCUI` | Links a brand to its generic |
| `strength` | `STRENGTH` | Needed for item 2 |
| `route` | `ROUTE` | |
| `doseForm` | `RXN_DOSE_FORM` | Needed for item 2, for example "Oral Tablet" |
| `isActive` | | `false` when suppressed, retired or gone from the file |
| `release` | | For example `202612` |

**Name:** write the units the usual way: `MG` → `mg`, `MCG` → `mcg`, `ML` → `mL`,
`MEQ` → `mEq`, `UNT` → `units`. Match whole words only, and change nothing else.
Write "units" in full, never "U".

### Import script

- Input: the path of the downloaded main file, `RxTerms<version>.txt`. Find columns by
  their header name, not by position. Stop with a clear error if one is missing.
- **Dry run by default.** It prints how many rows would be added, changed and turned
  off, and every dose form that is missing from the table in item 2. It writes only
  with `--apply`.
- Running it twice with the same file changes nothing.
- Set `isActive = false` when `SUPPRESS_FOR` or `IS_RETIRED` has a value, or when a
  medication is no longer in the file. **Never delete a row**, because a patient's
  medication may point to it.
- Write in batches inside one transaction, so a failed import leaves the old list.
- Stop if the file has less than 80% of the active rows we already have. It is
  probably incomplete.
- If each company has its own database, the table and the import are needed in each
  one, including newly created companies. Report how this works.

Loading a new file each month is a manual step for now. Do not add a scheduled job.

## 2. Dose types

Keep the dose types and the table below in **one code file**, so a correction from the
client changes one line.

### The dose types

| Code | Label | In the text, for 2 |
|---|---|---|
| `tablet` | tablet | 2 tablets |
| `capsule` | capsule | 2 capsules |
| `puff` | puff | 2 puffs |
| `spray` | spray | 2 sprays |
| `drop` | drop | 2 drops |
| `ml` | mL | 2 mL |
| `unit` | units | 2 units |
| `mg` | mg | 2 mg |
| `mcg` | mcg | 2 mcg |
| `g` | g | 2 g |
| `meq` | mEq | 2 mEq |
| `patch` | patch | 2 patches |
| `application` | application | 2 applications |
| `suppository` | suppository | 2 suppositories |
| `packet` | packet | 2 packets |
| `lozenge` | lozenge | 2 lozenges |
| `film` | film | 2 films |
| `piece` | piece | 2 pieces |
| `pad` | pad | 2 pads |
| `insert` | insert | 2 inserts |
| `enema` | enema | 2 enemas |
| `l_min` | L/min | 2 L/min |
| `each` | each | 2 each |

All of them, in this order, are called the **full list** below.

### From dose form to dose types

This covers all 126 dose forms in RxNorm (Dec 2026). Match on `doseForm`, ignoring
upper and lower case.

| Group | Dose types | Add strength unit | Dose forms |
|---|---|---|---|
| Tablets | `tablet` | No | Buccal Tablet; Chewable Extended Release Oral Tablet; Chewable Tablet; Delayed Release Oral Tablet; Disintegrating Oral Tablet; Effervescent Oral Tablet; Extended Release Oral Tablet; Oral Tablet; Sublingual Tablet; Sustained Release Buccal Tablet; Tablet for Oral Suspension |
| Capsules | `capsule` | No | Delayed Release Oral Capsule; Extended Release Oral Capsule; Oral Capsule |
| Inhalers | `puff` | No | Dry Powder Inhaler; Metered Dose Inhaler; Nasal Inhalant |
| Inhalation spray | `puff`, `spray` | No | Inhalation Spray |
| Inhalation powder | `capsule`, `puff` | No | Inhalation Powder |
| Sprays | `spray` | No | Metered Dose Nasal Spray; Mucosal Spray; Nasal Powder; Nasal Spray; Ophthalmic Spray; Oral Spray; Powder Spray; Rectal Spray; Topical Spray |
| Nose liquids | `drop`, `spray`, `ml` | No | Nasal Solution; Powder for Nasal Solution |
| Eye and ear drops | `drop` | No | Ophthalmic Solution; Ophthalmic Suspension; Otic Solution; Otic Suspension |
| Injections | `ml` | Yes | Auto-Injector; Cartridge; Injectable Foam; Injectable Solution; Injectable Suspension; Injection; Intraperitoneal Solution; Intratracheal Suspension; Intravesical Solution; Intravesical Suspension; Jet Injector; Pen Injector; Powder for Intravesical Solution; Powder for Intravesical Suspension; Powder for Pyelocalyceal Solution; Prefilled Syringe |
| Liquids | `ml` | Yes | Extended Release Suspension; Inhalation Solution; Inhalation Suspension; Oral Solution; Oral Suspension |
| Rinses | `ml` | No | Douche; Irrigation Solution; Mouthwash; Ophthalmic Irrigation Solution; Rectal Solution |
| Powders to mix | `packet`, `ml` | Yes | Granules for Oral Solution; Granules for Oral Suspension; Powder for Oral Solution; Powder for Oral Suspension |
| Dry powders | `packet` | Yes | Delayed Release Oral Granules; Oral Flakes; Oral Granules; Oral Pellet; Oral Powder; Sublingual Powder |
| Skin and mouth liquids | `application`, `ml` | No | Mucous Membrane Topical Solution; Topical Lotion; Topical Oil; Topical Solution; Topical Suspension |
| Creams, gels, ointments | `application` | No | Medicated Bar Soap; Medicated Liquid Soap; Medicated Shampoo; Nasal Gel; Nasal Ointment; Ophthalmic Cream; Ophthalmic Gel; Ophthalmic Ointment; Oral Cream; Oral Foam; Oral Gel; Oral Ointment; Oral Paste; Otic Gel; Otic Ointment; Paste; Rectal Cream; Rectal Foam; Rectal Gel; Rectal Ointment; Toothpaste; Topical Cream; Topical Foam; Topical Gel; Topical Liquefied Gas; Topical Ointment; Topical Powder; Vaginal Cream; Vaginal Foam; Vaginal Gel; Vaginal Ointment |
| Patches | `patch` | No | Medicated Patch; Medicated Tape; Transdermal System |
| Pads | `pad` | No | Medicated Pad |
| Suppositories | `suppository` | No | Rectal Suppository; Urethral Suppository |
| Vaginal inserts | `insert` | No | Vaginal Insert |
| Enemas | `enema`, `ml` | No | Enema |
| Films | `film` | No | Buccal Film; Oral Film; Sublingual Film; Vaginal Film |
| Lozenges | `lozenge` | No | Oral Lozenge |
| Gum | `piece` | No | Chewing Gum |
| Gases | `l_min` | No | Gas for Inhalation |
| Single items | `each` | No | Drug Implant; Intrauterine System; Oral Wafer; Vaginal System |
| Packs | the full list | No | Pack |

**Add strength unit = Yes** means a dose is also often written in the strength's own
unit ("40 mg" of a liquid, "10 units" of insulin):

- `fullName` contains `UNT/ML` → add `unit`. For Injections put it **first**, because
  insulin is ordered in units. This also covers insulin mixes.
- Otherwise, if `strength` has **one** number and its unit is mg, mcg, g or mEq, add
  that unit at the end. `40 mg/5ml` adds `mg`. `17 g` adds `g`.
- Add nothing for a mix of ingredients (`100-20 mg/ml`, `var units`), for `%`, or for
  an empty strength. It would not be clear which ingredient the amount is for.

**An unknown dose form** (a later file may have one) gives the full list and a log
warning. Never return an empty list: the clinician could not fill in the dose.

## 3. `GET /drugs/search?q=&limit=`

The response stays a **plain list** of objects with `name`. The released app reads
only that. Add the other fields:

```json
[
  {
    "name": "lisinopril 10 mg Oral Tablet",
    "rxcui": "314076",
    "strength": "10 mg",
    "route": "Oral Pill",
    "doseForm": "Oral Tablet",
    "source": "database",
    "doseTypes": [{ "code": "tablet", "label": "tablet" }]
  },
  {
    "name": "Multivitamin",
    "rxcui": null,
    "strength": null,
    "route": null,
    "doseForm": null,
    "source": "agency",
    "doseTypes": [
      { "code": "tablet", "label": "tablet" },
      { "code": "capsule", "label": "capsule" }
    ]
  }
]
```

(The second `doseTypes` is shortened here. It returns the full list.)

- **Every** word typed must match the start of a word in the name, display name,
  synonyms or brand name. `lisin 10` finds lisinopril 10 mg. Ignore case.
- Order: names that start with the text, then other matches. Within each, medications
  with one ingredient before mixes, then by name, then by strength **as a number**
  (2.5, 5, 10, not 10, 2.5, 5).
- Return only active medications. Return the same `name` only once.
- **Keep the names already used in the agency.** They come after the database results,
  with `source: "agency"`. Leave one out when it equals a database name. They are
  still needed: the public list has no multivitamin, for example. When `limit` cuts
  the list, keep room for up to 5 of them.
- "vitamin D3" must find `cholecalciferol`: the public list does not match them. Keep
  such extra names in one small list in the code. Start with only this one.
- An empty `q` keeps today's behavior. `limit` keeps its default, with a maximum of 50.
- Aim for under 200 ms with the full list loaded. Add the index it needs.

Also add **`GET /drugs/dose-types`**, which returns the full list as
`[{ "code", "label" }]`. The app uses it when a clinician types a medication that is
not in the list.

Both need a signed-in user, like the search does today.

## 4. Save the amount and the dose type

### Columns on the patient's medication

All can be null. The migration only adds columns.

| Column | Example |
|---|---|
| `rxcui` | `314076` |
| `doseAmount` (text) | `1`, `0.5`, `1-2` |
| `doseType` | `tablet` |

**Keep `dose`.** It stays the full text ("1 tablet") that the chart, the Medication
Profile PDF, the physician orders and the QA apps show. The backend writes it from the
amount and the type, so the two can never disagree.

### `POST /patient-medications` and `PATCH /patient-medications/:id`

New optional fields, next to today's:

```json
{ "rxcui": "314076", "doseAmount": "1", "doseType": "tablet" }
```

| The app sends | The backend does |
|---|---|
| `doseAmount` and `doseType` | Saves both and writes `dose` from them. Ignores a `dose` sent with them |
| Only `dose` (the app released today, and the QA apps) | Saves it as today. Fills the amount and type only if the text can be read exactly, else sets both to null |
| `doseAmount` that is an instruction ("per sliding scale"), no `doseType` | Saves it as `dose`, with `doseType` null |
| `doseAmount` that is a number or range, no `doseType` | 400 `Choose the dose type.` |
| `doseType` with no `doseAmount` | 400 `Enter the dose.` |
| An unknown `doseType` | 400 `Unknown dose type.` |
| `rxcui` that is not in the table | 400 `Unknown medication.` |
| None of the dose fields, on PATCH | Leaves the dose as it is |

- **Allowed numbers:** `1`, `0.5`, `1/2`, `1 1/2`, and ranges such as `1-2`. They must
  be above zero. Clean them before saving: `.5` → `0.5`, `5.0` → `5`, `5,000` →
  `5000`. A missing zero or an extra one can be read as ten times the dose.
- **Text:** singular for 1 or less (`1 tablet`, `0.5 tablet`, `1/2 tablet`), otherwise
  plural (`2 tablets`, `1-2 tablets`).
- **POST with `rxcui`:** save the name from our table, not the one sent, so the name
  and the id always match. Without `rxcui`, save the typed name as today.
- **PATCH does not change `rxcui`.** The medication is locked when it is edited. A
  different medication or strength means discontinue the old one and add a new one.
- `POST /patient-medications/:id/discontinue` and `/hold` do not change.

### Reading

`GET /patient-medications` and `GET /patient-medications/discontinued` add `rxcui`,
`doseAmount`, `doseType` and `doseTypes` to each row. The app needs `doseTypes` to edit
a medication. A row without `rxcui` gets the full list. A medication that is no longer
active still gets its own dose types.

**Medications already saved:** do not change them in the database. When a row has only
`dose`, work out the amount and type while reading, **only if the whole text is one
allowed number and one known dose type**:

| Saved text | Returned |
|---|---|
| `1 tablet`, `2 Tablets`, `40 mg` | Amount and type filled in |
| `1 tab in the morning`, `one tablet`, `20`, `10 mg/5 mL` | Both null. `dose` is returned as it is |

Never guess part of a dose.

### Physician orders

- Changing the amount or the type is a **dose change**: `orderDueAt` and the "changed"
  status work as they do for `dose` today.
- The same dose written another way is **not** a change: `1 Tablet` → `1 tablet` must
  not ask for a new order. Compare the amounts and types when both sides have them,
  else compare the texts.
- The import and the reading rule above never touch `orderDueAt`, `pocStatus` or
  `updatedAt`.
- Do not change the layout of the order's medication note. The app looks for its
  heading and lines when it updates the S-BAR.

### Check: code that reads the medication name

Names become longer: "lisinopril 10 mg Oral Tablet" instead of "Lisinopril". Find every
place that compares names, above all `GET /patient-medications/interactions`
(duplicate therapy and allergies) and the high-risk flag. They must still find a match
between old short names and new long ones. For example, "Lisinopril" and "lisinopril
10 mg Oral Tablet" are duplicate therapy.

**A missed allergy or duplicate is a patient safety problem.** Add tests for this
before releasing item 3.

## Tests

Use a small file with made-up rows for the import. No real patient data.

1. Import: the dry run writes nothing. `--apply` twice changes nothing the second time.
   A row missing from the new file is turned off, not deleted. A file that is too small
   is refused.
2. Every dose form in the table gives its dose types. An unknown one gives the full
   list.
3. These real medications give:

   | `rxcui` | Medication | Dose types, in order |
   |---|---|---|
   | 314076 | lisinopril 10 mg Oral Tablet | `tablet` |
   | 2123111 | albuterol Metered Dose Inhaler | `puff` |
   | 197731 | furosemide 40 mg in 5 mL Oral Solution | `ml`, `mg` |
   | 2002419 | insulin glargine 300 units/mL Pen Injector | `unit`, `ml` |
   | 312055 | nystatin Oral Suspension | `ml`, `unit` |
   | 876193 | polyethylene glycol 3350, 17 g | `packet`, `ml`, `g` |
   | 314072 | latanoprost eye drops | `drop` |
   | 577057 | fentanyl patch | `patch` |

4. Search: `lisin 10`, a brand name, `vitamin D3`, an agency-only name, no match, and
   an empty `q`.
5. Saving: every line of the "The app sends" table, on POST and on PATCH.
6. Text: `1 tablet`, `2 tablets`, `0.5 tablet`, `1-2 puffs`, `10 units`, `5 mL`.
7. Orders: `1 tablet` → `2 tablets` needs a new order. `1 Tablet` → `1 tablet` does not.
8. Old rows: each example in the reading table, and the row is not changed in the
   database.
9. Interactions: an old short name against a new long one, and an allergy to an
   ingredient against a long name.

## Not part of this

- End Date being required for antibiotics.
- A real drug-to-drug interaction check. RxTerms has no interaction data.
- Changing the names of medications already saved.
- Frequency. It stays the text it is today.

## Questions for the client

Work with the "until answered" column.

| # | Question | Until answered |
|---|---|---|
| Q1 | Is the list of dose types per dose form right? A clinician should check the table in item 2 | Use the table |
| Q2 | A medication that is not in the list: which dose types? | The full list |
| Q3 | Liquids and injections: offer mL **and** the strength unit (mg, units)? | Offer both |
| Q4 | Doses without a number, such as "per sliding scale"? | Allow them without a dose type |

## Release order

1. Migration and import, then items 3 and 4 on the backend. The released app keeps
   working, because every change only adds fields.
2. The EMR app is already built for this (Dose box, dropdown, "Discontinue" label) and
   follows the field names in this file, so tell us if you change any. It can be
   released before or after the backend.
3. **The app asks `GET /drugs/dose-types` each time the popup opens.** When it answers
   with a list, the app sends `doseAmount`, `doseType` and `rxcui`. When it fails, the
   app shows its own full list and sends only `dose` ("1 tablet"). So release
   `GET /drugs/dose-types` **together with or after** item 4, never before it.
4. The app always sends the `dose` text too. The QA Coordinator and QA Manager apps
   have their own copy of the popup, which still sends only `dose`.

## Report back

- Did `/drugs/search` match this description, or was there already a medication
  database?
- How many medications were loaded, and which dose forms were unknown?
- Does each company have its own database, and how do new companies get the list?
- Which places compared medication names, and what you changed there.
- Any field name that differs from this file.
- Example responses of `GET /drugs/search?q=lisinopril`, `GET /drugs/dose-types` and
  `GET /patient-medications`, with test data only.
