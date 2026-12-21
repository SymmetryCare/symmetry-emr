// ── Alert models ──────────────────────────────────────────────────────────────

class ClinicianAlertDataDashboard {
  final int alertId;
  final String alertHeading;
  final String alertBody;
  final String alertType;
  final bool alertResolve;
  final int fkPtId;
  final String createdAt;
  final List<AlertClinicianData> clinicians;

  ClinicianAlertDataDashboard({
    required this.alertId,
    required this.alertHeading,
    required this.alertBody,
    required this.alertType,
    required this.alertResolve,
    required this.fkPtId,
    required this.createdAt,
    required this.clinicians,
  });
}

/// The dashboard's Announcements card shows only general announcements to
/// staff (broadcasts: staff meeting, in-service, holidays), not the patient,
/// visit and discipline alerts the same endpoint returns; those are on the
/// Today's Visits rows.
const String kAnnouncementAlertType = 'broadcast';

bool isAnnouncement(ClinicianAlertDataDashboard a) =>
    a.alertType.trim().toLowerCase() == kAnnouncementAlertType;

/// The announcements among a clinician's alerts, in the order given.
List<ClinicianAlertDataDashboard> announcementsOnly(Iterable<ClinicianAlertDataDashboard> alerts) =>
    alerts.where(isAnnouncement).toList();

class AlertClinicianData {
  final int employeeId;
  final String fullName;
  final String imgurl;
  final String abbreviation;
  final String color;

  AlertClinicianData({
    required this.employeeId,
    required this.fullName,
    required this.imgurl,
    required this.abbreviation,
    required this.color,
  });
}

// ── Map models ────────────────────────────────────────────────────────────────

class ClinicianVisitsMapData {
  final ClinicianLocationData clinician;
  final List<VisitMapData> visits;

  ClinicianVisitsMapData({
    required this.clinician,
    required this.visits,
  });
}

class ClinicianLocationData {
  final int employeeId;
  final String name;
  final String? imageUrl;
  final double latitude;
  final double longitude;

  /// Working hours of the day ("08:00", "17:00"): the clinician's own from
  /// the profile, else the office hours. Optimize Routes plans within them.
  final String workStart;
  final String workEnd;

  /// "profile" | "office" | "default": where [workStart] / [workEnd] come from.
  final String workHoursSource;

  /// The clinic's wall clock when the server answered (its `clinicNow`),
  /// and the device's clock then: [clinicNowAt] runs it on from there.
  final DateTime? clinicNow;
  final DateTime receivedAt;

  /// The clinic's "now" (its wall clock, like visit times), whatever the
  /// device's time zone; null when the server did not send it.
  DateTime? clinicNowAt([DateTime? deviceNow]) {
    final at = clinicNow;
    if (at == null) return null;
    return at.add((deviceNow ?? DateTime.now()).difference(receivedAt));
  }

  ClinicianLocationData({
    required this.employeeId,
    required this.name,
    this.imageUrl,
    required this.latitude,
    required this.longitude,
    this.workStart = '08:00',
    this.workEnd = '17:00',
    this.workHoursSource = 'default',
    this.clinicNow,
    DateTime? receivedAt,
  }) : receivedAt = receivedAt ?? DateTime.now();
}

class VisitMapData {
  final int visitId;
  final int visitNumber;
  final int patientId;
  final String patientName;
  final String? patientImageUrl;
  final String address;
  final double latitude;
  final double longitude;
  final String visitStatus; // NOT_STARTED | IN_PROGRESS | VISITED
  final String visitDateTimeFrom;
  final String visitDateTimeTo;
  final bool isVisitMissed;

  /// Locked: Optimize Routes keeps its time.
  final bool timeLocked;

  VisitMapData({
    required this.visitId,
    required this.visitNumber,
    required this.patientId,
    required this.patientName,
    this.patientImageUrl,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.visitStatus,
    required this.visitDateTimeFrom,
    required this.visitDateTimeTo,
    this.isVisitMissed = false,
    this.timeLocked = false,
  });
}