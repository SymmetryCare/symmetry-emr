// Care Analysis response model. Every grouper/model-derived field is nullable:
// null means "not computed" and must be shown as unavailable, never guessed.
// Blocks listed in `estimated` hold rule-based estimates and are labelled so.

String? _s(dynamic v) => v?.toString();
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
double? _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
Map<String, dynamic>? _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;
List<Map<String, dynamic>>? _l(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : null;

class CareAnalysisData {
  final String status;
  final String? statusMessage;
  final List<CareAnalysisPeriod>? pdgmPeriods;
  final double? dfsActual;
  final double? dfsExpected;
  final bool hasVbp;
  final CareAnalysisTioc? tioc;
  final List<CareAdlRow>? adlImprovement;
  final List<CareAdlRow>? adlStartingScores;
  final List<CareOutcomeRow>? endOfEpisode;
  final List<CareOutcomeRow>? duringEpisode;
  final List<CareFrequencyPeriod>? frequencyGuidance;
  final List<String> notComputed;
  final List<String> estimated;

  /// True when [block] ('pdgm', 'vbp', 'adlImprovement', 'predictedOutcomes',
  /// 'frequencyGuidance', 'other.timelyInitiationOfCare') is a rule-based estimate.
  bool isEstimated(String block) => estimated.contains(block);

  CareAnalysisData({
    required this.status,
    this.statusMessage,
    this.pdgmPeriods,
    this.dfsActual,
    this.dfsExpected,
    this.hasVbp = false,
    this.tioc,
    this.adlImprovement,
    this.adlStartingScores,
    this.endOfEpisode,
    this.duringEpisode,
    this.frequencyGuidance,
    this.notComputed = const [],
    this.estimated = const [],
  });

  factory CareAnalysisData.fromJson(Map<String, dynamic> j) {
    final vbp = _m(_m(j['vbp'])?['dischargeFunctionScore']);
    final tioc = _m(_m(j['other'])?['timelyInitiationOfCare']);
    final outcomes = _m(j['predictedOutcomes']);
    return CareAnalysisData(
      status: _s(j['status']) ?? 'not_available',
      statusMessage: _s(j['statusMessage']),
      pdgmPeriods: _l(_m(j['pdgm'])?['periods'])
          ?.map(CareAnalysisPeriod.fromJson)
          .toList(),
      hasVbp: vbp != null,
      dfsActual: _d(vbp?['actual']),
      dfsExpected: _d(vbp?['expected']),
      tioc: tioc == null ? null : CareAnalysisTioc(met: tioc['met'] == true),
      adlImprovement:
          _l(j['adlImprovement'])?.map(CareAdlRow.fromJson).toList(),
      adlStartingScores:
          _l(j['adlStartingScores'])?.map(CareAdlRow.fromJson).toList(),
      endOfEpisode:
          _l(outcomes?['endOfEpisode'])?.map(CareOutcomeRow.fromJson).toList(),
      duringEpisode: _l(outcomes?['duringEpisode'])
          ?.map(CareOutcomeRow.fromJson)
          .toList(),
      frequencyGuidance: _l(j['frequencyGuidance'])
          ?.map(CareFrequencyPeriod.fromJson)
          .toList(),
      notComputed: (j['notComputed'] is List)
          ? (j['notComputed'] as List).map((e) => '$e').toList()
          : const [],
      estimated: (j['estimated'] is List)
          ? (j['estimated'] as List).map((e) => '$e').toList()
          : const [],
    );
  }
}

class CareAnalysisPeriod {
  final int periodNumber;
  final String? hhrg;
  final int? lupaThreshold;
  final String? admissionSource;
  final String? timing;
  final String? clinicalGroupLabel;
  final String? functionalImpairment;
  final String? comorbidityAdjustment;

  CareAnalysisPeriod({
    required this.periodNumber,
    this.hhrg,
    this.lupaThreshold,
    this.admissionSource,
    this.timing,
    this.clinicalGroupLabel,
    this.functionalImpairment,
    this.comorbidityAdjustment,
  });

  factory CareAnalysisPeriod.fromJson(Map<String, dynamic> j) =>
      CareAnalysisPeriod(
        periodNumber: _i(j['periodNumber']) ?? 0,
        hhrg: _s(j['hhrg']),
        lupaThreshold: _i(j['lupaThreshold']),
        admissionSource: _s(j['admissionSource']),
        timing: _s(j['timing']),
        clinicalGroupLabel: _s(_m(j['clinicalGroup'])?['label']),
        functionalImpairment: _s(j['functionalImpairment']),
        comorbidityAdjustment: _s(j['comorbidityAdjustment']),
      );
}

class CareAnalysisTioc {
  final bool met;
  CareAnalysisTioc({required this.met});
}

class CareAdlRow {
  final String oasisItem;
  final String label;
  final int? startingScore;
  final String? probability;

  CareAdlRow({
    required this.oasisItem,
    required this.label,
    this.startingScore,
    this.probability,
  });

  factory CareAdlRow.fromJson(Map<String, dynamic> j) => CareAdlRow(
        oasisItem: _s(j['oasisItem']) ?? '',
        label: _s(j['label']) ?? '',
        startingScore: _i(j['startingScore']),
        probability: _s(j['probability']),
      );
}

class CareOutcomeRow {
  final String label;
  final String? probability;
  CareOutcomeRow({required this.label, this.probability});

  factory CareOutcomeRow.fromJson(Map<String, dynamic> j) => CareOutcomeRow(
        label: _s(j['label']) ?? '',
        probability: _s(j['probability']),
      );
}

class CareFrequencyPeriod {
  final int periodNumber;
  final String lengthOfStay;
  final List<CareDisciplineVisits> disciplines;

  CareFrequencyPeriod({
    required this.periodNumber,
    required this.lengthOfStay,
    required this.disciplines,
  });

  factory CareFrequencyPeriod.fromJson(Map<String, dynamic> j) =>
      CareFrequencyPeriod(
        periodNumber: _i(j['periodNumber']) ?? 0,
        lengthOfStay: _s(j['lengthOfStay']) ?? '',
        disciplines: (_l(j['disciplines']) ?? [])
            .map(CareDisciplineVisits.fromJson)
            .toList(),
      );
}

class CareDisciplineVisits {
  final String discipline;
  final String? predictedVisits;
  final String? likelihood; // none | moderate | high | null

  CareDisciplineVisits({
    required this.discipline,
    this.predictedVisits,
    this.likelihood,
  });

  factory CareDisciplineVisits.fromJson(Map<String, dynamic> j) =>
      CareDisciplineVisits(
        discipline: _s(j['discipline']) ?? '',
        predictedVisits: _s(j['predictedVisits']),
        likelihood: _s(j['likelihood']),
      );
}
