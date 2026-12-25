class CaseConferenceRepository {
  static String _patientForm = '/patient-form';
  static String _manager = '/manager';
  static String _caseConference = '/case-conference';

  // ── Tab constants ──────────────────────────────────────────────
  static const String tabRecertDc         = 'recert-dc';
  static const String tabWoundCare        = 'wound-care';
  static const String tabVisitUtilization = 'visit-utilization';
  // tabAllPatients = null → omit tab param entirely (returns all)

  // ── Tab index → query string ───────────────────────────────────
  static const List<String?> tabValues = [
    tabRecertDc,          // index 0 — Recert/DC
    tabWoundCare,         // index 1 — Wound Care
    tabVisitUtilization,  // index 2 — Visit Utilization
    null,                 // index 3 — All Patients (no tab filter)
  ];

  // ── Endpoint ───────────────────────────────────────────────────
  static String getCaseConference({
    required String? tab,   // nullable — null = all patients
    required int page,
    required int limit,
    int? patientId,
    int? employeeId,
    String? dateFrom,
    String? dateTo,
  }) {
    String path = '$_patientForm$_manager$_caseConference?page=$page&limit=$limit';
    if (tab != null && tab.isNotEmpty) path += '&tab=$tab';
    if (patientId != null) path += '&patientId=$patientId';
    if (employeeId != null) path += '&employeeId=$employeeId';
    if (dateFrom != null) path += '&dateFrom=$dateFrom';
    if (dateTo != null) path += '&dateTo=$dateTo';
    return path;
  }
}