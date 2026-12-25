// "Request LVN to follow" (task list 1.6): who follows up each of the
// patient's disciplines in RIS, and the assistants the clinician may ask for
// (GET /discipline/patient/:ptId/follow-ups, discipline_follow_ups_api.dart).

/// A clinician as the follow-ups list gives them.
class FollowUpClinician {
  const FollowUpClinician({
    required this.employeeId,
    required this.name,
    required this.abbreviation,
    this.assistant = false,
  });

  final int employeeId;
  final String name;

  /// RN, LVN, PTA...
  final String abbreviation;

  /// An LVN, PTA, COTA...: works under the discipline's lead.
  final bool assistant;

  factory FollowUpClinician.fromJson(Map<String, dynamic> json) =>
      FollowUpClinician(
        employeeId: (json['employeeId'] as num?)?.toInt() ?? 0,
        name: (json['name'] ?? '').toString(),
        abbreviation: (json['abbreviation'] ?? '').toString(),
        assistant: json['assistant'] == true,
      );
}

/// One discipline with assistants (RN, PT, OT).
class DisciplineFollowUp {
  const DisciplineFollowUp({
    required this.discipline,
    this.followUp,
    this.assistants = const [],
  });

  /// The lead: RN, PT, OT.
  final String discipline;

  /// Who has Follow Up in RIS Assignment & Clinicians; null: nobody.
  final FollowUpClinician? followUp;

  /// The active assistants the clinician may name.
  final List<FollowUpClinician> assistants;

  /// An assistant follows up in RIS.
  bool get assistantFollows => followUp?.assistant == true;

  factory DisciplineFollowUp.fromJson(Map<String, dynamic> json) =>
      DisciplineFollowUp(
        discipline: (json['discipline'] ?? '').toString().trim().toUpperCase(),
        followUp: json['followUp'] is Map
            ? FollowUpClinician.fromJson(
                Map<String, dynamic>.from(json['followUp'] as Map))
            : null,
        assistants: [
          if (json['assistants'] is List)
            for (final a in json['assistants'] as List)
              if (a is Map)
                FollowUpClinician.fromJson(Map<String, dynamic>.from(a)),
        ],
      );
}

/// The follow-ups response by lead discipline (RN, PT, OT).
Map<String, DisciplineFollowUp> disciplineFollowUpsFrom(Object? data) => {
      if (data is List)
        for (final row in data)
          if (row is Map)
            for (final f in [
              DisciplineFollowUp.fromJson(Map<String, dynamic>.from(row))
            ])
              if (f.discipline.isNotEmpty) f.discipline: f,
    };
