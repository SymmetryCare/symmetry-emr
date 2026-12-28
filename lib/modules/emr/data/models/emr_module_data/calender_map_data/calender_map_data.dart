/// What a visit held by a Physician Order shows in place of its clinician.
const String kWaitingForSignature = 'Waiting for signature';

/// A `calendar-by-patient` row held until its Physician Order is signed
/// (task 3.3): it has no clinician until then.
bool isHeldForSignature(Map<String, dynamic> row) => row['heldForOrderFormId'] != null;

class ClinicianCalendarVisitData {
  final int? visitId;
  final int? patientId;
  final String? patientName;
  final String? patientImgUrl;
  final String? primaryDiagnosis;
  final String? visitTypeName;
  final bool? isAuthorized;
  final String? location;
  final String? distance;
  final bool? inZone;
  final String? visiteDateTimeFrom;
  final String? visitDateTimeTo;
  final bool? isVisitCompleted;
  final bool? isVisitMissed;
  final bool? isRescheduled;
  final bool? onWay;
  final List<HolidayData>? holidayList;
  final String? discipline; // employee type abbreviation: RN, LVN, PT ...
  final String? disciplineColor; // its colour, "#6c5ce7"
  /// Whether the signed-in user may move it (a clinician only moves their
  /// own discipline's visits); null when the server does not say.
  final bool? canMove;
  /// Whether the signed-in supervising clinician may take it ("Assign to me").
  final bool? canAssignToMe;
  /// Another clinician's visit of the signed-in clinician's patient (a PT /
  /// OT / ST reassessment shown to the nurse), read-only.
  final bool teamVisit;
  /// Who does a [teamVisit] ("Jane Doe"), else null.
  final String? clinicianName;
  /// Locked: Map > Optimize Routes keeps its time (e.g. a patient seen only
  /// at 9 AM).
  final bool timeLocked;
  /// Held by a Physician Order until the physician signs it (task 3.3): no
  /// clinician yet, shown as "Waiting for signature".
  final bool waitingForSignature;

  ClinicianCalendarVisitData({
    this.visitId,
    this.patientId,
    this.patientName,
    this.patientImgUrl,
    this.primaryDiagnosis,
    this.visitTypeName,
    this.isAuthorized,
    this.location,
    this.distance,
    this.inZone,
    this.visiteDateTimeFrom,
    this.visitDateTimeTo,
    this.isVisitCompleted,
    this.isVisitMissed,
    this.isRescheduled,
    this.onWay,
    this.holidayList,
    this.discipline,
    this.disciplineColor,
    this.canMove,
    this.canAssignToMe,
    this.teamVisit = false,
    this.clinicianName,
    this.timeLocked = false,
    this.waitingForSignature = false,
  });

  /// A copy with the fields Edit Details can change, used to show the edit
  /// in the list at once while the calendar reloads in the background.
  ClinicianCalendarVisitData copyWith({
    String? visitTypeName,
    String? visiteDateTimeFrom,
    String? visitDateTimeTo,
  }) {
    return ClinicianCalendarVisitData(
      visitId: visitId,
      patientId: patientId,
      patientName: patientName,
      patientImgUrl: patientImgUrl,
      primaryDiagnosis: primaryDiagnosis,
      visitTypeName: visitTypeName ?? this.visitTypeName,
      isAuthorized: isAuthorized,
      location: location,
      distance: distance,
      inZone: inZone,
      visiteDateTimeFrom: visiteDateTimeFrom ?? this.visiteDateTimeFrom,
      visitDateTimeTo: visitDateTimeTo ?? this.visitDateTimeTo,
      isVisitCompleted: isVisitCompleted,
      isVisitMissed: isVisitMissed,
      isRescheduled: isRescheduled,
      onWay: onWay,
      holidayList: holidayList,
      discipline: discipline,
      disciplineColor: disciplineColor,
      canMove: canMove,
      canAssignToMe: canAssignToMe,
      teamVisit: teamVisit,
      clinicianName: clinicianName,
      timeLocked: timeLocked,
      waitingForSignature: waitingForSignature,
    );
  }
}

class HolidayData {
  final String date;
  final String holidayName;

  HolidayData({required this.date, required this.holidayName});

  factory HolidayData.fromJson(Map<String, dynamic> json) => HolidayData(
    date: json['date'] ?? '',
    holidayName: json['holidayName'] ?? '',
  );
}