# Patient Chart: Authorization API (backend request)

**Screen:** EMR → Patients → open a patient → Patient Chart (landing page), right-hand
"Active Authorization" section and its "View Old Auth" popup.

**Status (2026-12-08):** both still show sample data. EMR has no API that returns a
patient's insurance authorizations. The rest of the page (Need Correction, Late
Documentation, Pending, Ch/Ep dropdown) is already live.

## Why the existing APIs are not enough

`GET /patient-referral/{patientId}/billing-summary` (used by Billing) has the
**latest** authorization decision only: `authorization.referenceNumber`,
`authorization.decidedAt`, `billingDetails.authorization.approvedVisits`,
`validFrom`, `validTo`. It has:

- no history, so "View Old Auth" would have nothing to list,
- no used / remaining visit counts,
- no "added by" person,
- and it is a Billing endpoint that clinicians may not be allowed to call.

## Requested endpoint

```
GET /patient-authorization/patient/{patientId}?chartId={chartId}&episodeId={episodeId}
```

- `chartId` / `episodeId` optional. When given, return the authorizations that
  overlap that episode. The page reloads when the user changes the Ch/Ep dropdown.
- Must be callable by clinicians (same access as the patient chart).
- Newest first.

### Response

```json
{
  "data": [
    {
      "authorizationId": 12,
      "authorizationNumber": "AUTH-2",
      "isActive": true,
      "status": "approved",
      "createdAt": "2025-02-15T16:17:00Z",
      "createdBy": { "employeeId": 44, "name": "Henry, Rebecca" },
      "effectiveFrom": "2025-02-15",
      "effectiveTo": "2025-07-05",
      "authorizedVisits": 5,
      "usedVisits": 1,
      "remainingVisits": 4,
      "discipline": "SN",
      "insuranceName": "Medicare"
    }
  ]
}
```

| Field | Shown as | Notes |
|---|---|---|
| `authorizationNumber` | "Authorization #2" | String; payer reference number is fine |
| `createdAt` | "Added 2/15/2025, 8:17:00 AM PST" | ISO with offset; the app formats it in the agency time zone |
| `createdBy.name` | "By Henry, Rebecca" | "Last, First" |
| `effectiveFrom` / `effectiveTo` | "Effective: 02/15/2025 - 07/05/2025" | Date only |
| `authorizedVisits` / `usedVisits` / `remainingVisits` | Authorized / Used / Remaining columns | `used` = completed visits counted against this auth |
| `isActive` | Green bar in "Active Authorization"; the rest (red bar) go in "View Old Auth" | At most one `true` per patient + insurance |

Empty `data` → the app shows "No active authorization".

## Questions for backend

1. Is an authorization per patient, per insurance, or per discipline? If per
   discipline, should the section show one card per discipline?
2. How is `usedVisits` counted: completed visits, or scheduled ones too?
3. Are denied / pending requests included, or only approved ones?

## Frontend

When this exists, wire it in
`lib/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart`
(`ChartAuthorization`, `sampleActiveAuthorization`, `sampleOldAuthorizations`) and
`patient_chart_screen.dart` / `patient_chart_view_old_auth_popup.dart`. Search for
`TODO(backend)`.
