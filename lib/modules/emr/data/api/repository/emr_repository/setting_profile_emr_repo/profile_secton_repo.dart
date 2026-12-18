class ProfileSectonRepo {
  static String timeOff            = "/time-off";
  static String employeeDocuments  = "/employee-documents/getBy";
  static String uploadDocument     = "/employee-documents/uploadDocumentbase64";
  static String timeOffTypes       = "/time-off-types";
  static String leaveTypes         = "/leave-types";
  static String patientVisits      = "/patient-visits";
  static String employees          = "/employees";
  static String clinicianEarning   = "/patient-visits/earning";
  static String employeeUpdateList = "/employee-documents/ByemployeeIdGrouped";
  static String employeeDocumentTypeSetup = "/employee-document-type-setup";

  static String assignedPatients = "/patient-referral/clinician/assigned-patients";


  static String getEmployeeDocumentsById({required int employeeId, required String approve, required String searchText}) {
    return "$employeeUpdateList/$employeeId/$approve/$searchText";
  }

  static String uploadEmployeeDocument({
    required int employeeDocumentTypeMetaDataId,
    required int employeeDocumentTypeSetupId,
    required int employeeId,
  }) {
    return "$uploadDocument/$employeeDocumentTypeMetaDataId/$employeeDocumentTypeSetupId/$employeeId";
  }

  static String getTimeOffTypes() {
    return timeOffTypes;
  }

  static String addTimeOff() {
    return "/$timeOff";
  }

  static String getLeaveTypes() {
    return leaveTypes;
  }

  static String getTimeOffHistory({required int employeeId}) {
    return "$timeOff/$employeeId/history";
  }

  static String getCompletedVisitsStats() {
    return "$patientVisits/clinician/completed-visits-stats";
  }

  static String getClinicianProfile() {
    return "$employees/me/clinician";
  }

  static String updateEmployee({required int employeeId}) {
    return "$employees/$employeeId";
  }

  static String getClinicianEarning({required int clinicianId}) {
    return "$clinicianEarning/$clinicianId";
  }

  static String getTodayCompletedVisits() {
    return "$patientVisits/clinician/today/completed";
  }

  static String getEmployeeDocumentTypeSetupByMetaDataId({
    required int employeeDocumentTypeMetaDataId,
  }) {
    return "$employeeDocumentTypeSetup/ByDocumentTypeMetaDataId/$employeeDocumentTypeMetaDataId";
  }

  static String getEssentialDocs() {
    return "$employeeDocumentTypeSetup/essential-docs";
  }

  // ── new
  static String getClinicianCalendar({
    required String dateFrom,
    required String dateTo,
  }) {
    return "$patientVisits/clinician/calendar/$dateFrom/$dateTo";
  }

  /// PT / OT / ST reassessments of the signed-in nurse's patients.
  static String getTeamReassessments({
    required String dateFrom,
    required String dateTo,
  }) {
    return "$patientVisits/clinician/team-reassessments/$dateFrom/$dateTo";
  }

  /// Every visit of one patient (all clinicians and disciplines).
  static String getPatientCalendar({
    required int patientId,
    required String dateFrom,
    required String dateTo,
  }) {
    return "$patientVisits/calendar-by-patient/$dateFrom/$dateTo/$patientId";
  }



  static String getAssignedPatients({
    String search = 'all',
    String statusFilter = 'all',
  }) {
    return "$assignedPatients/$search/$statusFilter";
  }

//---------alert--------------------------

  static String getAlertByPatient({
    required int patientId,
    required String alertType,
    int? episodeId,
    bool? includeResolved,
  }) {
    final q = <String>[
      if (episodeId != null && episodeId > 0) 'episodeId=$episodeId',
      if (includeResolved != null) 'includeResolved=$includeResolved',
    ];
    final query = q.isEmpty ? '' : '?${q.join('&')}';
    return '/alert/ByPatient/$patientId/$alertType$query';
  }

  static String alertCountsByPatient({required int patientId}) =>
      '/alert/ByPatient/$patientId/counts';

  static const String alertCategories = '/alert/categories';
  static String alertTargetsByPatient({required int patientId}) =>
      '/alert/ByPatient/$patientId/targets';
  static const String createAlert = '/alert';

  static String resolveAlert({required int alertId}) => '/alert/$alertId/resolve';
  static String reopenAlert({required int alertId}) => '/alert/$alertId/reopen';
  static String alertAttachments({required int alertId}) =>
      '/alert/$alertId/attachments';
  static String alertAttachment(
          {required int alertId, required int attachmentId}) =>
      '/alert/$alertId/attachments/$attachmentId';

  static String updateAlert({required int alertId}) {
    return '/alert/$alertId';
  }

  static String deleteAlert({required int alertId}) {
    return '/alert/$alertId';
  }

}


