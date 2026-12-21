/// One alert as built by the backend's `presentAlerts` (alert-view.ts).
class ClinicianAlertData {
  final int alertId;
  final String alertHeading;
  final String alertBody;
  final String alertType;
  final bool alertResolve;
  final String createdAt;
  final List<AlertClinician> clinicians;

  /// `updated_at`; send it back on PATCH so the server can answer 409 when
  /// someone else changed the alert meanwhile.
  final String? updatedAt;
  final int? episodeId;
  final String? category; // Safety, Medication, ...
  final String? priority; // High | Medium | Low
  final AlertClinician? createdBy;
  final String? resolvedAt;
  final AlertClinician? resolvedBy;
  final String? resolutionNote;
  final List<AlertAttachment> attachments;

  // visit alert extras
  final int? visitId;
  final String? visiteDateTimeFrom; // holds `visitDateTimeFrom`
  final String? visitDateTimeTo;
  final String? visitType; // short code: SOC, RECERT, ...
  final String? visitTypeName;
  final String? visitNumber;

  // discipline alert extras
  final int? disciplineId;
  final String? discipline;
  final String? disciplineAbbreviation;

  ClinicianAlertData({
    required this.alertId,
    required this.alertHeading,
    required this.alertBody,
    required this.alertType,
    required this.alertResolve,
    required this.createdAt,
    required this.clinicians,
    this.updatedAt,
    this.episodeId,
    this.category,
    this.priority,
    this.createdBy,
    this.resolvedAt,
    this.resolvedBy,
    this.resolutionNote,
    this.attachments = const [],
    this.visitId,
    this.visiteDateTimeFrom,
    this.visitDateTimeTo,
    this.visitType,
    this.visitTypeName,
    this.visitNumber,
    this.disciplineId,
    this.discipline,
    this.disciplineAbbreviation,
  });

  /// The heading to show above the text, or null when it only repeats it.
  /// Alerts are written without a heading now; the backend makes one from
  /// the text (one line, cut at 120 characters with "…").
  String? get headingToShow {
    final h = alertHeading.trim();
    final b = alertBody.trim();
    if (h.isEmpty || b.isEmpty || h == b) return null;
    final flat = b.replaceAll(RegExp(r'\s+'), ' ');
    if (h == flat) return null;
    if (h.endsWith('…') &&
        flat.startsWith(h.substring(0, h.length - 1).trimRight())) {
      return null;
    }
    return h;
  }

  static int? asInt(dynamic v) =>
      v is num ? v.toInt() : int.tryParse('${v ?? ''}');
  static String? asStr(dynamic v) => v?.toString();

  factory ClinicianAlertData.fromJson(Map<String, dynamic> j) {
    final rawClinicians = (j['clinicians'] as List?) ?? const [];
    final rawAttachments = (j['attachments'] as List?) ?? const [];
    final createdBy = j['created_by'];
    final resolvedBy = j['resolved_by'];
    return ClinicianAlertData(
      alertId: asInt(j['alert_id']) ?? 0,
      alertHeading: asStr(j['alert_heading']) ?? '',
      alertBody: asStr(j['alert_body']) ?? '',
      alertType: asStr(j['alert_type']) ?? '',
      alertResolve: j['alert_resolve'] == true,
      createdAt: asStr(j['created_at']) ?? '',
      clinicians: rawClinicians
          .whereType<Map>()
          .map((c) => AlertClinician.fromJson(Map<String, dynamic>.from(c)))
          .toList(),
      updatedAt: asStr(j['updated_at']),
      episodeId: asInt(j['episode_id']),
      category: asStr(j['category']),
      priority: asStr(j['priority']),
      createdBy: createdBy is Map
          ? AlertClinician.fromJson(Map<String, dynamic>.from(createdBy))
          : null,
      resolvedAt: asStr(j['resolved_at']),
      resolvedBy: resolvedBy is Map
          ? AlertClinician.fromJson(Map<String, dynamic>.from(resolvedBy))
          : null,
      resolutionNote: asStr(j['resolution_note']),
      attachments: rawAttachments
          .whereType<Map>()
          .map((a) => AlertAttachment.fromJson(Map<String, dynamic>.from(a)))
          .toList(),
      visitId: asInt(j['visit_id']),
      // `visiteDateTimeFrom` (misspelt) is the legacy key the backend still sends.
      visiteDateTimeFrom:
          asStr(j['visitDateTimeFrom'] ?? j['visiteDateTimeFrom']),
      visitDateTimeTo: asStr(j['visitDateTimeTo']),
      visitType: asStr(j['visit_type'] ?? j['visitType']),
      visitTypeName: asStr(j['visit_type_name']),
      visitNumber: asStr(j['visit_number'] ?? j['visitNumber']),
      disciplineId: asInt(j['discipline_id']),
      discipline: asStr(j['discipline']),
      disciplineAbbreviation: asStr(j['disciplineAbbreviation']),
    );
  }
}

/// A tagged clinician, or the creator / resolver of an alert (those may have
/// no employee id, e.g. an agency admin).
class AlertClinician {
  final int employeeId;
  final String fullName;
  final String imgUrl;
  final String abbreviation;
  final String color;

  AlertClinician({
    required this.employeeId,
    required this.fullName,
    required this.imgUrl,
    required this.abbreviation,
    required this.color,
  });

  factory AlertClinician.fromJson(Map<String, dynamic> c) => AlertClinician(
        employeeId: ClinicianAlertData.asInt(c['employeeId']) ?? 0,
        fullName: ClinicianAlertData.asStr(c['fullName']) ?? '',
        imgUrl: ClinicianAlertData.asStr(c['imgurl']) ?? '',
        abbreviation: ClinicianAlertData.asStr(c['abbreviation']) ?? '',
        color: ClinicianAlertData.asStr(c['color']) ?? '',
      );
}

class AlertAttachment {
  /// Position in the alert's attachment list; used to delete it.
  final int id;
  final String fileName;
  final String url;
  final String? contentType;

  AlertAttachment({
    required this.id,
    required this.fileName,
    required this.url,
    this.contentType,
  });

  factory AlertAttachment.fromJson(Map<String, dynamic> a) => AlertAttachment(
        id: ClinicianAlertData.asInt(a['id']) ?? 0,
        fileName: ClinicianAlertData.asStr(a['fileName']) ?? '',
        url: ClinicianAlertData.asStr(a['url']) ?? '',
        contentType: ClinicianAlertData.asStr(a['contentType']),
      );
}

/// Alert counts per tab (`/alert/ByPatient/:id/counts`).
class AlertCounts {
  final int patient;
  final int visit;
  final int discipline;
  final int unresolvedTotal;
  const AlertCounts({
    this.patient = 0,
    this.visit = 0,
    this.discipline = 0,
    this.unresolvedTotal = 0,
  });

  factory AlertCounts.fromJson(Map<String, dynamic> j) => AlertCounts(
        patient: ClinicianAlertData.asInt(j['patient']) ?? 0,
        visit: ClinicianAlertData.asInt(j['visit']) ?? 0,
        discipline: ClinicianAlertData.asInt(j['discipline']) ?? 0,
        unresolvedTotal: ClinicianAlertData.asInt(j['unresolvedTotal']) ?? 0,
      );
}

class AlertCategory {
  final String key;
  final String label;
  const AlertCategory(this.key, this.label);
}

/// The Alerts screen's history: alerts not reviewed yet first, newest first;
/// reviewed (resolved) ones below them, the latest reviewed first. Only the
/// ones not reviewed show on the dashboard (the server leaves the rest out).
List<ClinicianAlertData> alertHistory(Iterable<ClinicianAlertData> alerts) {
  final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  DateTime at(String? value) => DateTime.tryParse(value ?? '') ?? epoch;
  int newestFirst(DateTime a, DateTime b, int idA, int idB) {
    final byTime = b.compareTo(a);
    return byTime != 0 ? byTime : idB.compareTo(idA);
  }

  final open = [for (final a in alerts) if (!a.alertResolve) a]..sort(
      (a, b) => newestFirst(at(a.createdAt), at(b.createdAt), a.alertId, b.alertId));
  final reviewed = [for (final a in alerts) if (a.alertResolve) a]..sort(
      (a, b) => newestFirst(at(a.resolvedAt ?? a.createdAt),
          at(b.resolvedAt ?? b.createdAt), a.alertId, b.alertId));
  return [...open, ...reviewed];
}
