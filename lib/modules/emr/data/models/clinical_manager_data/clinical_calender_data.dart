class ClinicianCalendarData {
  final String dateRangeFrom;
  final String dateRangeTo;
  final List<ClinicianCalendarVisitData> visits;

  ClinicianCalendarData({
    required this.dateRangeFrom,
    required this.dateRangeTo,
    required this.visits,
  });
}

class ClinicianCalendarVisitData {
  final int visitId;
  final int patientId;
  final String patientName;
  final String patientImgUrl;
  final String visitTypeName;
  final String visiteDateTimeFrom;
  final String visitDateTimeTo;
  final bool isVisitCompleted;
  final bool isVisitMissed;
  final bool isRescheduled;
  final bool onWay;
  final bool inZone;
  final ClinicianCalendarClinicianData? clinician; // nullable - visit may be unassigned

  ClinicianCalendarVisitData({
    required this.visitId,
    required this.patientId,
    required this.patientName,
    required this.patientImgUrl,
    required this.visitTypeName,
    required this.visiteDateTimeFrom,
    required this.visitDateTimeTo,
    required this.isVisitCompleted,
    required this.isVisitMissed,
    required this.isRescheduled,
    required this.onWay,
    required this.inZone,
    this.clinician,
  });
}

class ClinicianCalendarClinicianData {
  final int employeeId;
  final String name;
  final String imgurl;
  final ClinicianCalendarEmployeeTypeData? employeeType; // nullable - guard in manager too

  ClinicianCalendarClinicianData({
    required this.employeeId,
    required this.name,
    required this.imgurl,
    this.employeeType,
  });
}

class ClinicianCalendarEmployeeTypeData {
  final int employeeTypeId;
  final String employeeType;
  final String abbreviation;
  final String color;

  ClinicianCalendarEmployeeTypeData({
    required this.employeeTypeId,
    required this.employeeType,
    required this.abbreviation,
    required this.color,
  });
}