import 'package:symmetry_emr/app/services/time/clinic_time.dart';

// ── Data: GET /patient-visits/clinician/dashboard-summary ────────────────────

/// How close a Late / Today's Documentation visit is to the agency's billing
/// deadline for its insurance: red within about a week (or past it), yellow
/// a little before that. Each agency sets the days.
enum BillingUrgency {
  yellow,
  red;

  static BillingUrgency? parse(Object? value) => switch ('${value ?? ''}'.trim().toLowerCase()) {
        'red' => red,
        'yellow' => yellow,
        _ => null,
      };
}

/// A visit in one of the summary lists (recerts, late / pending documentation).
class SummaryVisit {
  final int visitId;
  final int patientId;
  final String patientName;
  final String mrn;
  final String imgUrl;
  final String visitType;
  final DateTime? from;
  final DateTime? to;
  final DateTime? dueAt;
  final int? completionPercentage;

  /// Late / Pending Documentation rows: the discipline's Notes to Clinician,
  /// shown when the row is flipped. Empty: the row opens the patient instead.
  final String visitNote;

  /// Late / Pending Documentation rows: the visit's note (Patient_Form) the
  /// % column opens; null when none was started.
  final int? patientFormId;

  /// Late / Pending Documentation rows without a visit (a non-visit discharge
  /// form, task 2.5): the day the form was given to the clinician.
  final DateTime? formDate;

  /// Late / Pending Documentation rows: how near the agency's billing
  /// deadline for the visit's insurance is (red, yellow or none), the
  /// deadline itself and that insurance.
  final BillingUrgency? billingUrgency;
  final DateTime? billingDeadline;
  final String billingInsurance;

  /// Recert rows only: the row is a Recert/DC decision still to make, whatever
  /// its visit's type (a patient with no visit left has only done visits).
  final bool needsDecision;

  /// Recert rows only: the episode end and its recert window.
  final DateTime? episodeTo;
  final DateTime? recertWindowFrom;
  final DateTime? recertWindowTo;

  const SummaryVisit({
    required this.visitId,
    required this.patientId,
    required this.patientName,
    required this.mrn,
    required this.imgUrl,
    required this.visitType,
    required this.from,
    required this.to,
    required this.dueAt,
    this.completionPercentage,
    this.visitNote = '',
    this.patientFormId,
    this.formDate,
    this.billingUrgency,
    this.billingDeadline,
    this.billingInsurance = '',
    this.needsDecision = false,
    this.episodeTo,
    this.recertWindowFrom,
    this.recertWindowTo,
  });

  /// A form with no visit: visitId is null or 0 (non-visit discharge OASIS
  /// or discharge summary).
  bool get isNonVisit => visitId <= 0;

  /// The day the row is listed on: the visit's, else the form's own.
  DateTime? get documentDate => from ?? formDate;

  /// Tells rows apart. Rows without a visit all have visitId 0, so they go
  /// by their form.
  String get rowKey => isNonVisit ? 'form-${patientFormId ?? 0}' : '$visitId';

  factory SummaryVisit.fromJson(Map<String, dynamic> j) => SummaryVisit(
        visitId: (j['visitId'] as num?)?.toInt() ?? 0,
        patientId: (j['patientId'] as num?)?.toInt() ?? 0,
        patientName: '${j['patientName'] ?? ''}',
        mrn: j['mrn'] == null ? '' : '${j['mrn']}',
        imgUrl: '${j['patientImgUrl'] ?? ''}',
        visitType: '${j['visitType'] ?? ''}',
        from: ClinicTime.parse(j['visitDateTimeFrom'] as String?),
        to: ClinicTime.parse(j['visitDateTimeTo'] as String?),
        dueAt: ClinicTime.parse(j['documentationDueAt'] as String?),
        completionPercentage: switch (j['completionPercentage']) {
          final num value when value.isFinite => value.round(),
          final String value => int.tryParse(value),
          _ => null,
        },
        visitNote: '${j['visitNote'] ?? j['note'] ?? ''}'.trim(),
        patientFormId: switch (j['patientFormId']) {
          final num id when id > 0 => id.toInt(),
          _ => null,
        },
        formDate: ClinicTime.parse(j['formDate'] as String?),
        billingUrgency: BillingUrgency.parse(j['billingUrgency']),
        billingDeadline: ClinicTime.parse(j['billingDeadline'] as String?),
        billingInsurance: '${j['billingInsurance'] ?? ''}'.trim(),
        needsDecision: j['needsDecision'] == true,
        episodeTo: ClinicTime.parse(j['episodeTo'] as String?),
        recertWindowFrom: ClinicTime.parse(j['recertWindowFrom'] as String?),
        recertWindowTo: ClinicTime.parse(j['recertWindowTo'] as String?),
      );
}

/// A patient in the authorization list.
class SummaryAuth {
  final int patientId;
  final String patientName;
  final String mrn;
  final String imgUrl;
  final String insurance;
  final String status;

  /// Remaining authorized visits on the primary insurance.
  final int? currentAuth;

  /// Visits scheduled for the next 60 days that need the authorization.
  final int? requestedAuth;

  const SummaryAuth({
    required this.patientId,
    required this.patientName,
    required this.mrn,
    required this.imgUrl,
    required this.insurance,
    required this.status,
    this.currentAuth,
    this.requestedAuth,
  });

  factory SummaryAuth.fromJson(Map<String, dynamic> j) => SummaryAuth(
        patientId: (j['patientId'] as num?)?.toInt() ?? 0,
        patientName: '${j['patientName'] ?? ''}',
        mrn: j['mrn'] == null ? '' : '${j['mrn']}',
        imgUrl: '${j['patientImgUrl'] ?? ''}',
        insurance: '${j['insurance'] ?? ''}',
        status: '${j['authorizationStatus'] ?? ''}',
        currentAuth: (j['currentAuth'] as num?)?.toInt(),
        requestedAuth: (j['requestedAuth'] as num?)?.toInt(),
      );
}

/// A patient's last reassessment / supervisory visit (any clinician). With
/// none on record the server sends the start of care instead, so the
/// "Last … Date" columns always have a date.
class SummaryFollowUp {
  final int patientId;
  final DateTime? lastReassessmentAt;
  final DateTime? lastSupervisoryAt;

  /// Start of the episode in effect (or of care).
  final DateTime? episodeFrom;

  /// The patient's next reassessment / supervisory visit, whoever it is
  /// booked with ("Closest Scheduled Visit"); null when none is booked.
  final SummaryNextVisit? nextReassessment;
  final SummaryNextVisit? nextSupervisory;

  /// The patient's due therapy reassessments and supervisory visits, worked
  /// out by the server (plan 4.2), soonest first.
  final List<SummaryDue> supervision;

  const SummaryFollowUp({
    required this.patientId,
    this.lastReassessmentAt,
    this.lastSupervisoryAt,
    this.episodeFrom,
    this.nextReassessment,
    this.nextSupervisory,
    this.supervision = const [],
  });

  // Wall-clock dates: only the calendar day matters.
  static DateTime? _day(Object? v) {
    final d = DateTime.tryParse('${v ?? ''}');
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  factory SummaryFollowUp.fromJson(Map<String, dynamic> j) => SummaryFollowUp(
        patientId: (j['patientId'] as num?)?.toInt() ?? 0,
        lastReassessmentAt: _day(j['lastReassessmentAt']) ?? _day(j['episodeFrom']),
        lastSupervisoryAt: _day(j['lastSupervisoryAt']) ?? _day(j['episodeFrom']),
        episodeFrom: _day(j['episodeFrom']),
        nextReassessment: SummaryNextVisit.fromJson(j['nextReassessment']),
        nextSupervisory: SummaryNextVisit.fromJson(j['nextSupervisory']),
        supervision: [
          if (j['supervision'] is List)
            for (final d in j['supervision'] as List)
              if (SummaryDue.fromJson(d) case final due?) due,
        ],
      );
}

/// A due therapy reassessment (PT / OT / ST, every 30 days, the therapist
/// only) or supervisory visit (aide, LVN / PTA / COTA) from the server's
/// rules (GET /patient-visits/patient/:id/supervision, plan 4.1).
class SummaryDue {
  /// THERAPY_REASSESSMENT, AIDE_SUPERVISION or ASSISTANT_SUPERVISION.
  final String kind;

  /// Whose clock: the therapy discipline, or the supervised aide / assistant.
  final String discipline;

  /// The last visit that reset it; null when none has yet.
  final DateTime? lastAt;
  final DateTime dueAt;

  /// OK, DUE_SOON (5 days or less) or OVERDUE.
  final String status;

  const SummaryDue({
    required this.kind,
    required this.discipline,
    required this.dueAt,
    this.lastAt,
    this.status = 'OK',
  });

  bool get isReassessment => kind == 'THERAPY_REASSESSMENT';

  /// Null when [v] is not an item with a due date.
  static SummaryDue? fromJson(Object? v) {
    if (v is! Map) return null;
    final due = SummaryFollowUp._day(v['dueAt']);
    if (due == null) return null;
    final last = v['last'];
    return SummaryDue(
      kind: '${v['kind'] ?? ''}',
      discipline: '${v['discipline'] ?? ''}'.trim().toUpperCase(),
      dueAt: due,
      lastAt: last is Map ? SummaryFollowUp._day(last['at']) : null,
      status: '${v['status'] ?? 'OK'}',
    );
  }
}

/// A booked visit and the clinician it is booked with.
class SummaryNextVisit {
  final int visitId;
  final DateTime at;
  final int employeeId;
  final String clinicianName;
  final String clinicianImgUrl;
  final String employeeTypeAbbreviation;
  final String employeeTypeColor;

  const SummaryNextVisit({
    required this.visitId,
    required this.at,
    this.employeeId = 0,
    this.clinicianName = '',
    this.clinicianImgUrl = '',
    this.employeeTypeAbbreviation = '',
    this.employeeTypeColor = '',
  });

  /// Null when [v] is not a visit with a date.
  static SummaryNextVisit? fromJson(Object? v) {
    if (v is! Map) return null;
    final at = SummaryFollowUp._day(v['at']);
    if (at == null) return null;
    String s(Object? x) => (x ?? '').toString().trim();
    return SummaryNextVisit(
      visitId: (v['visitId'] as num?)?.toInt() ?? 0,
      at: at,
      employeeId: (v['employeeId'] as num?)?.toInt() ?? 0,
      clinicianName: s(v['clinicianName']),
      clinicianImgUrl: s(v['clinicianImgUrl']),
      employeeTypeAbbreviation: s(v['employeeTypeAbbreviation']),
      employeeTypeColor: s(v['employeeTypeColor']),
    );
  }
}

class DashboardSummary {
  final int recertsCount;
  final int authorizationCount;
  final int lateCount;
  final int pendingCount;
  final List<SummaryVisit> recerts;
  final List<SummaryAuth> authorization;
  final List<SummaryVisit> late;
  final List<SummaryVisit> pending;
  final Map<int, SummaryFollowUp> followUps;

  const DashboardSummary({
    required this.recertsCount,
    required this.authorizationCount,
    required this.lateCount,
    required this.pendingCount,
    required this.recerts,
    required this.authorization,
    required this.late,
    required this.pending,
    this.followUps = const {},
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> j) {
    final counts = (j['counts'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) => [
          for (final e in (j[key] as List? ?? const []))
            f((e as Map).cast<String, dynamic>())
        ];
    final recerts = list('recerts', SummaryVisit.fromJson);
    final auth = list('authorization', SummaryAuth.fromJson);
    final late = list('lateDocumentation', SummaryVisit.fromJson);
    final pending = list('pendingDocumentation', SummaryVisit.fromJson);
    int n(String k, int fallback) => (counts[k] as num?)?.toInt() ?? fallback;
    return DashboardSummary(
      recertsCount: n('recerts', recerts.length),
      authorizationCount: n('authorization', auth.length),
      lateCount: n('lateDocumentation', late.length),
      pendingCount: n('pendingDocumentation', pending.length),
      recerts: recerts,
      authorization: auth,
      late: late,
      pending: pending,
      followUps: {
        for (final f in list('followUpHistory', SummaryFollowUp.fromJson))
          if (f.patientId > 0) f.patientId: f,
      },
    );
  }
}
