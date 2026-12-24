// Clinician Type Master (Clinician Reference Guide §12, implementation plan
// 2.4): what each discipline may do and who supervises whom, from
// GET /employee-types/clinician-master, instead of lists of 'PTA' / 'COTA'
// in each rule file. Pure Dart (no widgets, no API), tested on the VM; the
// loader is clinician_master_api.dart.
//
// Until the server's rows arrive, [ClinicianMaster.current] holds the
// guide's defaults, the same values the backend seeds.

/// One discipline's rules (the fields the EMR uses).
class ClinicianTypeRules {
  const ClinicianTypeRules({
    required this.code,
    required this.parentDiscipline,
    this.oasisEligible = false,
    this.evaluationPermitted = false,
    this.requiresSupervisor = false,
    this.supervisorCodes = const [],
    this.canSuperviseCodes = const [],
    this.supervisionIntervalDays,
  });

  /// RN, LVN, PT, PTA, ...
  final String code;

  /// SN, PT, OT, ST, MSW, RD or HHA.
  final String parentDiscipline;
  final bool oasisEligible;
  final bool evaluationPermitted;
  final bool requiresSupervisor;
  final List<String> supervisorCodes;
  final List<String> canSuperviseCodes;

  /// Days from one supervisory visit to the next.
  final int? supervisionIntervalDays;

  factory ClinicianTypeRules.fromJson(Map<String, dynamic> json) {
    List<String> codes(Object? v) => [
          for (final c in (v is List ? v : const [])) '$c'.trim().toUpperCase(),
        ];
    final days = json['supervisionIntervalDays'];
    return ClinicianTypeRules(
      code: '${json['code'] ?? ''}'.trim().toUpperCase(),
      parentDiscipline: '${json['parentDiscipline'] ?? ''}'.trim().toUpperCase(),
      oasisEligible: json['oasisEligible'] == true,
      evaluationPermitted: json['evaluationPermitted'] == true,
      requiresSupervisor: json['requiresSupervisor'] == true,
      supervisorCodes: codes(json['supervisorCodes']),
      canSuperviseCodes: codes(json['canSuperviseCodes']),
      supervisionIntervalDays: days is num ? days.toInt() : null,
    );
  }
}

/// The guide's defaults (backend clinician-type-master.ts).
const kClinicianTypeDefaults = <ClinicianTypeRules>[
  ClinicianTypeRules(
      code: 'RN',
      parentDiscipline: 'SN',
      oasisEligible: true,
      evaluationPermitted: true,
      canSuperviseCodes: ['LVN', 'HHA']),
  ClinicianTypeRules(
      code: 'LVN',
      parentDiscipline: 'SN',
      requiresSupervisor: true,
      supervisorCodes: ['RN'],
      supervisionIntervalDays: 30),
  ClinicianTypeRules(
      code: 'PT',
      parentDiscipline: 'PT',
      oasisEligible: true,
      evaluationPermitted: true,
      canSuperviseCodes: ['PTA', 'HHA']),
  ClinicianTypeRules(
      code: 'PTA',
      parentDiscipline: 'PT',
      requiresSupervisor: true,
      supervisorCodes: ['PT'],
      supervisionIntervalDays: 30),
  ClinicianTypeRules(
      code: 'OT',
      parentDiscipline: 'OT',
      oasisEligible: true,
      evaluationPermitted: true,
      canSuperviseCodes: ['COTA', 'HHA']),
  ClinicianTypeRules(
      code: 'COTA',
      parentDiscipline: 'OT',
      requiresSupervisor: true,
      supervisorCodes: ['OT'],
      supervisionIntervalDays: 30),
  ClinicianTypeRules(
      code: 'ST',
      parentDiscipline: 'ST',
      oasisEligible: true,
      evaluationPermitted: true,
      canSuperviseCodes: ['HHA']),
  ClinicianTypeRules(code: 'MSW', parentDiscipline: 'MSW', evaluationPermitted: true),
  ClinicianTypeRules(code: 'RD', parentDiscipline: 'RD', evaluationPermitted: true),
  ClinicianTypeRules(
      code: 'HHA',
      parentDiscipline: 'HHA',
      requiresSupervisor: true,
      supervisorCodes: ['RN', 'PT', 'OT', 'ST'],
      supervisionIntervalDays: 14),
];

/// Names some tenants still use for a discipline.
const kClinicianCodeAliases = {'LPN': 'LVN', 'OTA': 'COTA', 'SLP': 'ST', 'RDN': 'RD'};

class ClinicianMaster {
  ClinicianMaster(Iterable<ClinicianTypeRules> rows)
      : _byCode = {
          for (final r in kClinicianTypeDefaults) r.code: r,
          // The server's row wins over the default; with two of a code, the first.
          ...{for (final r in rows.toList().reversed) if (r.code.isNotEmpty) r.code: r},
        };

  final Map<String, ClinicianTypeRules> _byCode;

  /// The guide's defaults.
  static final ClinicianMaster defaults = ClinicianMaster(const []);

  /// The tenant's master once loaded, the defaults until then.
  static ClinicianMaster current = defaults;

  Iterable<ClinicianTypeRules> get all => _byCode.values;

  /// The discipline code of an employee type abbreviation: trimmed, upper
  /// case, HTML tags dropped, old names mapped (LPN → LVN).
  static String codeOf(String? abbreviation) {
    final a = (abbreviation ?? '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .trim()
        .toUpperCase();
    return kClinicianCodeAliases[a] ?? a;
  }

  ClinicianTypeRules? rulesOf(String? abbreviation) => _byCode[codeOf(abbreviation)];

  /// The member of [parentDiscipline] that needs no supervisor (SN → RN).
  String? leadOfFamily(String parentDiscipline) {
    for (final r in _byCode.values) {
      if (r.parentDiscipline == parentDiscipline && !r.requiresSupervisor) return r.code;
    }
    return null;
  }

  /// An assistant (LVN, PTA, COTA): supervised, and under another member of
  /// its family. An aide (HHA) is supervised but its own discipline.
  bool isAssistant(String? abbreviation) {
    final r = rulesOf(abbreviation);
    if (r == null || !r.requiresSupervisor) return false;
    final lead = leadOfFamily(r.parentDiscipline);
    return lead != null && lead != r.code;
  }

  /// The discipline whose visits [abbreviation] works: its own, or for an
  /// assistant the one it works under (LVN → RN). The code itself when unknown.
  String leadOf(String? abbreviation) {
    final r = rulesOf(abbreviation);
    if (r == null) return codeOf(abbreviation);
    return isAssistant(r.code) ? leadOfFamily(r.parentDiscipline)! : r.code;
  }

  /// The assistants working under [lead] (RN → [LVN]).
  List<String> assistantsOf(String? lead) {
    final l = codeOf(lead);
    return [
      for (final r in _byCode.values)
        if (isAssistant(r.code) && leadOf(r.code) == l) r.code,
    ];
  }

  /// Whether a [supervisor] of this discipline supervises [staff].
  bool supervises(String? supervisor, String? staff) =>
      rulesOf(supervisor)?.canSuperviseCodes.contains(codeOf(staff)) ?? false;
}
