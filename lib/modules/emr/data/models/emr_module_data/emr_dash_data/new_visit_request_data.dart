class RequestVisitData {
  final int visitId;
  final String? visitStatus;
  final String? visitDateTime;
  final String? warning;
  final int ptId;
  final int mrn;
  final String patientName;
  final String patientImage;
  final int patientGenderId;
  final String genderName;
  final int patientAge;
  final int primaryDiagnosisId;
  final String primaryDiagnosisName;
  final String visitType;
  final String visitTimeframeFrom;
  final String visitTimeframeTo;

  /// The visit time frame (30 Dec 2026 call): SOC and ROC 48 hours, an
  /// evaluation SOC day 0 + 5, others the frequency week. '' from an older
  /// backend, which then falls back to the visit's own dates.
  final String timeFrameFrom;
  final String timeFrameTo;

  /// False for visits that are not SOC, ROC or evaluation: they cannot be
  /// approved for another day (reject instead).
  final bool canApproveDifferentDay;
  /// Sent to this clinician by the Scheduler's Pending auto-assign: an X
  /// stands in for Reject.
  final bool autoAssignRequest;
  final String? requestType;
  final String isZone;
  final int zoneId;
  final String zoneName;
  final String patientAddress;
  final double distance;
  final String visitNote;
  final double visitCharge;
  final List<VisitListItemData> visitList;

  RequestVisitData({
    required this.visitId,
    this.visitStatus,
    this.visitDateTime,
    this.warning,
    required this.ptId,
    required this.mrn,
    required this.patientName,
    required this.patientImage,
    required this.patientGenderId,
    required this.genderName,
    required this.patientAge,
    required this.primaryDiagnosisId,
    required this.primaryDiagnosisName,
    required this.visitType,
    required this.visitTimeframeFrom,
    required this.visitTimeframeTo,
    this.timeFrameFrom = '',
    this.timeFrameTo = '',
    this.canApproveDifferentDay = true,
    this.autoAssignRequest = false,
    this.requestType,
    required this.isZone,
    required this.zoneId,
    required this.zoneName,
    required this.patientAddress,
    required this.distance,
    required this.visitNote,
    required this.visitCharge,
    required this.visitList,
  });
}

class VisitListItemData {
  final int visitId;
  final String visitDateFrom;
  final String visitDateTo;
  final int employeeTypeId;
  final String employeeTypeAbbreviation;
  final String employeeTypeColor;

  VisitListItemData({
    required this.visitId,
    required this.visitDateFrom,
    required this.visitDateTo,
    required this.employeeTypeId,
    required this.employeeTypeAbbreviation,
    required this.employeeTypeColor,
  });
}

class RequestVisitResponseData {
  final String todaysDate;
  final List<RequestVisitData> visits;

  RequestVisitResponseData({
    required this.todaysDate,
    required this.visits,
  });
}