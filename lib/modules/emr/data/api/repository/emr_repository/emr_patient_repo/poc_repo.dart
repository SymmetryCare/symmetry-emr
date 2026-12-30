/// Plan of Care endpoints (backend: modules/clinical/plan-of-care).
/// The episode is left out so the backend uses the patient's current one.
class PocRepository {
  static const String _poc = '/plan-of-care';

  static String _q(Map<String, String?> params) {
    final parts = [
      for (final e in params.entries)
        if (e.value != null && e.value!.isNotEmpty)
          '${e.key}=${Uri.encodeQueryComponent(e.value!)}',
    ];
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }

  // ── Checklist sections ─────────────────────────────────────────────────────
  static String sectionOptions(String sectionKey) => '$_poc/options/$sectionKey';

  static String section({required int ptId, required String sectionKey}) =>
      '$_poc/patient/$ptId/sections/$sectionKey';

  // ── Eligibility ────────────────────────────────────────────────────────────
  static String eligibilityOptions() => '$_poc/options/eligibility';
  static String eligibility({required int ptId}) => '$_poc/patient/$ptId/eligibility';

  // ── Diagnoses ──────────────────────────────────────────────────────────────
  static String diagnoses({required int ptId}) => '$_poc/patient/$ptId/diagnoses';
  static String diagnosisHistory({required int diagnosisId}) =>
      '$_poc/diagnoses/$diagnosisId/history';
  static String icdSearch({required String q, int limit = 50}) =>
      '/diagnosis-master/search${_q({'q': q, 'limit': '$limit'})}';

  // ── Interventions / goals, frequencies ─────────────────────────────────────
  static String interventionsGoals({required int ptId}) =>
      '$_poc/patient/$ptId/interventions-goals';
  static String frequencies({required int ptId}) => '$_poc/patient/$ptId/frequencies';

  // ── Item history, document ─────────────────────────────────────────────────
  static String itemHistory({required int itemId}) => '$_poc/items/$itemId/history';
  static String document({required int ptId}) => '$_poc/patient/$ptId/document';

  // ── Order status ───────────────────────────────────────────────────────────
  static String orderStatus({required int ptId}) => '$_poc/patient/$ptId/order-status';

  // ── Medications and allergies ──────────────────────────────────────────────
  static String medications({required int ptId}) =>
      '/patient-medications${_q({'patientId': '$ptId'})}';
  static String allergies({required int ptId}) =>
      '/patient-allergies${_q({'patientId': '$ptId'})}';
  static String discontinued({required int ptId}) =>
      '/patient-medications/discontinued${_q({'patientId': '$ptId'})}';
  /// [details]: ask for severity, full text and how far the check got. A
  /// backend without them answers its plain list.
  static String interactions({required int ptId, bool details = true}) =>
      '/patient-medications/interactions${_q({
            'patientId': '$ptId',
            'includeAllergies': 'true',
            if (details) 'details': 'true',
          })}';
  static String medicationsRoot() => '/patient-medications';
  static String medication({required int medicationId}) =>
      '/patient-medications/$medicationId';
  static String medicationInformation({required int medicationId}) =>
      '/patient-medications/$medicationId/information';
  static String drugSearch({required String q, int limit = 20}) =>
      '/drugs/search${_q({'q': q, 'limit': '$limit'})}';
  static String doseTypes() => '/drugs/dose-types';
  static String ordersRoot() => '/physician-orders';
  static String orders({required int ptId}) =>
      '/physician-orders${_q({'patientId': '$ptId'})}';
  static String allergiesRoot() => '/patient-allergies';
  static String allergenSearch({required String q, int limit = 20}) =>
      '/allergens/search${_q({'q': q, 'limit': '$limit'})}';
  static String allergy({required int allergyId}) => '/patient-allergies/$allergyId';
}
