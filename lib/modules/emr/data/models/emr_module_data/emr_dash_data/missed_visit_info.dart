/// What the clinician filled in on the Miss Visit popup, as Visit Details
/// gets it back (`missedVisit` of GET /patient-visits/visit-details/{id}).
/// A ticked "Other" is shown with the text typed for it.
class MissedVisitInfo {
  final String reason;
  final bool isAttemptedVisit;
  final String? photoUrl;
  final List<String> actionsTaken;
  final String? actionsTakenOther;
  final DateTime? notificationDate;
  final String? notificationTime;
  final List<String> individualsNotified;
  final List<String> notificationMethods;
  final String? notificationMethodOther;

  const MissedVisitInfo({
    this.reason = '',
    this.isAttemptedVisit = false,
    this.photoUrl,
    this.actionsTaken = const [],
    this.actionsTakenOther,
    this.notificationDate,
    this.notificationTime,
    this.individualsNotified = const [],
    this.notificationMethods = const [],
    this.notificationMethodOther,
  });

  static String? _text(Object? v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  static List<String> _list(Object? v) => [
        for (final e in (v is List ? v : const []))
          if (_text(e) case final String s) s,
      ];

  /// Null when the response has no missed-visit record.
  static MissedVisitInfo? fromJson(Object? json) {
    if (json is! Map) return null;
    final date = DateTime.tryParse('${json['notificationDate'] ?? ''}');
    return MissedVisitInfo(
      reason: _text(json['reason']) ?? '',
      isAttemptedVisit: json['isAttemptedVisit'] == true,
      photoUrl: _text(json['photoUrl']),
      actionsTaken: _list(json['actionsTaken']),
      actionsTakenOther: _text(json['actionsTakenOther']),
      // A calendar date: keep the day as sent.
      notificationDate: date == null ? null : DateTime(date.year, date.month, date.day),
      notificationTime: _text(json['notificationTime']),
      individualsNotified: _list(json['individualsNotified']),
      notificationMethods: _list(json['notificationMethods']),
      notificationMethodOther: _text(json['notificationMethodOther']),
    );
  }

  static const _actionLabels = {
    'contracted_representative': 'Contacted authorized representative, caregivers, family, friends',
    'rescheduled': 'Rescheduled for later in week',
    'rescheduled_later': 'Rescheduled for later in week',
    'contacted_physician': 'Contacted Physician',
  };
  static const _individualLabels = {
    'clinical_manager': 'Clinical Manager',
    'physician': 'Physician',
  };
  static const _methodLabels = {'phone': 'Phone', 'fax': 'Fax'};

  static String _label(String code, Map<String, String> labels, String? other) {
    if (code.toLowerCase() == 'other') return other == null ? 'Other' : 'Other: $other';
    return labels[code] ?? code.replaceAll('_', ' ');
  }

  /// "Contacted Physician", "Other: Left a voicemail…"
  List<String> get actionLabels =>
      [for (final a in actionsTaken) _label(a, _actionLabels, actionsTakenOther)];

  List<String> get individualLabels =>
      [for (final i in individualsNotified) _label(i, _individualLabels, null)];

  List<String> get methodLabels =>
      [for (final m in notificationMethods) _label(m, _methodLabels, notificationMethodOther)];
}
