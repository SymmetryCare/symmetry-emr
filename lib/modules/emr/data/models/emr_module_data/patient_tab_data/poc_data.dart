// Plan of Care models. Shapes follow the backend in
// Symmetry-Application-BE/src/modules/clinical/plan-of-care (JSON is
// camelCase, dates YYYY-MM-DD, no response envelope).

import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';

String _s(dynamic v) => v == null ? '' : v.toString();
String? _sn(dynamic v) => v?.toString();
int? _i(dynamic v) => v is int ? v : (v == null ? null : int.tryParse(v.toString()));
bool _b(dynamic v) => v == true;
Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<Map<String, dynamic>> _ml(dynamic v) =>
    v is List ? [for (final e in v) _m(e)] : <Map<String, dynamic>>[];
List<String> _sl(dynamic v) => v is List ? [for (final e in v) e.toString()] : <String>[];

/// "2025-04-12" (or an ISO timestamp) to "04/12/2025"; '' when empty.
String pocDate(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final d = DateTime.tryParse(raw);
  if (d == null) return raw;
  return DateFormat('MM/dd/yyyy').format(d.isUtc ? d.toLocal() : d);
}

/// ISO timestamp to "04/08/2024 | 8:55AM"; '' when empty.
String pocDateTime(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final d = DateTime.tryParse(raw);
  if (d == null) return raw;
  final l = d.toLocal();
  return '${DateFormat('MM/dd/yyyy').format(l)} | ${DateFormat('h:mma').format(l)}';
}

/// Who/what entered an item ("SourceInfo").
class PocSource {
  final String formName;
  final String clinicianName;
  final String discipline;
  final String date;
  const PocSource({
    this.formName = '',
    this.clinicianName = '',
    this.discipline = '',
    this.date = '',
  });

  factory PocSource.fromJson(dynamic j) {
    final m = _m(j);
    return PocSource(
      formName: _s(m['formName']),
      clinicianName: _s(m['clinicianName']),
      discipline: _s(m['disciplineAbbreviation']),
      date: _s(m['date']),
    );
  }
}

/// One ticked checklist item (a "PocItem").
class PocItem {
  final int itemId;
  final int? optionId;
  final String label;
  final String? value;
  final bool isCustom;
  final String startDate;
  final PocSource source;
  const PocItem({
    required this.itemId,
    required this.optionId,
    required this.label,
    required this.value,
    required this.isCustom,
    required this.startDate,
    required this.source,
  });

  factory PocItem.fromJson(Map<String, dynamic> m) => PocItem(
        itemId: _i(m['itemId']) ?? 0,
        optionId: _i(m['optionId']),
        label: _s(m['label']),
        value: _sn(m['value']),
        isCustom: _b(m['isCustom']),
        startDate: _s(m['startEffectiveDate']),
        source: PocSource.fromJson(m['source']),
      );
}

class PocCategoryItems {
  final String categoryKey;
  final String name;
  final List<PocItem> items;
  const PocCategoryItems(this.categoryKey, this.name, this.items);
}

/// GET .../sections/{sectionKey} (and the PUT response).
class PocSectionData {
  final String section;
  final List<PocCategoryItems> categories;
  const PocSectionData(this.section, this.categories);

  factory PocSectionData.fromJson(dynamic j) {
    final m = _m(j);
    return PocSectionData(_s(m['section']), [
      for (final c in _ml(m['categories']))
        PocCategoryItems(_s(c['categoryKey']), _s(c['name']),
            [for (final i in _ml(c['items'])) PocItem.fromJson(i)]),
    ]);
  }
}

class PocOption {
  final int optionId;
  final String label;
  final bool hasBlank;
  const PocOption(this.optionId, this.label, this.hasBlank);
}

class PocOptionCategory {
  final String categoryKey;
  final String name;
  final List<PocOption> options;
  const PocOptionCategory(this.categoryKey, this.name, this.options);
}

/// GET /plan-of-care/options/{sectionKey}.
class PocSectionOptions {
  final List<PocOptionCategory> categories;
  const PocSectionOptions(this.categories);

  factory PocSectionOptions.fromJson(dynamic j) {
    final m = _m(j);
    return PocSectionOptions([
      for (final c in _ml(m['categories']))
        PocOptionCategory(_s(c['categoryKey']), _s(c['name']), [
          for (final o in _ml(c['options']))
            PocOption(_i(o['optionId']) ?? 0, _s(o['label']), _b(o['hasBlank'])),
        ]),
    ]);
  }
}

// ── Eligibility ──────────────────────────────────────────────────────────────

class PocEligibilityData {
  final String narrative;
  final String homeboundStart;
  final List<String> criteria;
  final List<String> devices;
  final String otherText;
  final bool normalInability;
  final String conditionNarrative;
  final bool f2fNotRequired;
  final String f2fDate; // YYYY-MM-DD
  final String f2fText;
  final String f2fStart;
  const PocEligibilityData({
    this.narrative = '',
    this.homeboundStart = '',
    this.criteria = const [],
    this.devices = const [],
    this.otherText = '',
    this.normalInability = false,
    this.conditionNarrative = '',
    this.f2fNotRequired = false,
    this.f2fDate = '',
    this.f2fText = '',
    this.f2fStart = '',
  });

  factory PocEligibilityData.fromJson(dynamic j) {
    final m = _m(j);
    final hb = _m(m['homebound']);
    final l1 = _m(hb['level1']);
    final l2 = _m(hb['level2']);
    final f = _m(m['faceToFace']);
    return PocEligibilityData(
      narrative: _s(hb['narrative']),
      homeboundStart: _s(hb['startEffectiveDate']),
      criteria: _sl(l1['criteria']),
      devices: _sl(l1['devices']),
      otherText: _s(l1['otherText']),
      normalInability: _b(l2['normalInabilityToLeaveHome']),
      conditionNarrative: _s(l2['conditionNarrative']),
      f2fNotRequired: _b(f['notRequired']),
      f2fDate: _s(f['encounterDate']),
      f2fText: _s(f['certificationText']),
      f2fStart: _s(f['startEffectiveDate']),
    );
  }

  bool get hasHomebound => narrative.isNotEmpty || criteria.isNotEmpty;
  bool get hasFaceToFace => f2fNotRequired || f2fText.isNotEmpty || f2fDate.isNotEmpty;
}

/// GET /plan-of-care/options/eligibility.
class PocEligibilityOptions {
  final List<MapEntry<String, String>> level1;
  final List<MapEntry<String, String>> devices;
  const PocEligibilityOptions(this.level1, this.devices);

  factory PocEligibilityOptions.fromJson(dynamic j) {
    final m = _m(j);
    List<MapEntry<String, String>> pairs(dynamic v) =>
        [for (final e in _ml(v)) MapEntry(_s(e['key']), _s(e['label']))];
    return PocEligibilityOptions(pairs(m['level1Criteria']), pairs(m['devices']));
  }

  String level1Label(String key) {
    for (final e in level1) {
      if (e.key == key) return e.value;
    }
    return key;
  }

  String deviceLabel(String key) {
    for (final e in devices) {
      if (e.key == key) return e.value;
    }
    return key;
  }
}

// ── Diagnoses ────────────────────────────────────────────────────────────────

class PocDiagnosisData {
  final int? diagnosisId;
  final String code;
  final String description;
  final int rating;
  final String sourceTag;
  final String sourceDetail;
  final String startDate;
  const PocDiagnosisData({
    required this.diagnosisId,
    required this.code,
    required this.description,
    required this.rating,
    required this.sourceTag,
    required this.sourceDetail,
    required this.startDate,
  });

  factory PocDiagnosisData.fromJson(Map<String, dynamic> m) => PocDiagnosisData(
        diagnosisId: _i(m['diagnosisId']),
        code: _s(m['icd10Code']),
        description: _s(m['description']),
        rating: _i(m['symptomControlRating']) ?? 0,
        sourceTag: _s(m['sourceTag']),
        sourceDetail: _s(m['sourceDetail']),
        startDate: _s(m['startEffectiveDate']),
      );
}

/// GET/PATCH /plan-of-care/patient/{id}/diagnoses.
class PocDiagnoses {
  final PocDiagnosisData? primary;
  final List<PocDiagnosisData> secondary;
  /// True when nothing is saved yet and the rows come from the referral.
  final bool seededFromReferral;
  const PocDiagnoses(this.primary, this.secondary, {this.seededFromReferral = false});

  factory PocDiagnoses.fromJson(dynamic j) {
    final m = _m(j);
    return PocDiagnoses(
      m['primary'] == null ? null : PocDiagnosisData.fromJson(_m(m['primary'])),
      [for (final d in _ml(m['secondary'])) PocDiagnosisData.fromJson(d)],
      seededFromReferral: _b(m['seededFromReferral']),
    );
  }

  /// Primary first, then the secondary ones, in order.
  List<PocDiagnosisData> get all => [if (primary != null) primary!, ...secondary];
}

/// One ICD-10 search hit (GET /diagnosis-master/search).
class PocIcdResult {
  final String code;
  final String description;
  const PocIcdResult(this.code, this.description);
}

// ── Interventions / goals ────────────────────────────────────────────────────

class PocIgEntry {
  final int itemId;
  final String bodySystem;
  final String text;
  final String achieveBy;
  final String startDate;
  final PocSource source;
  const PocIgEntry({
    required this.itemId,
    required this.bodySystem,
    required this.text,
    required this.achieveBy,
    required this.startDate,
    required this.source,
  });

  factory PocIgEntry.fromJson(Map<String, dynamic> m) => PocIgEntry(
        itemId: _i(m['itemId']) ?? 0,
        bodySystem: _s(m['bodySystem']),
        text: _s(m['text']),
        achieveBy: _s(m['achieveByDate']),
        startDate: _s(m['startEffectiveDate']),
        source: PocSource.fromJson(m['source']),
      );
}

class PocIgDiscipline {
  final String discipline;
  final List<PocIgEntry> interventions;
  final List<PocIgEntry> goals;
  const PocIgDiscipline(this.discipline, this.interventions, this.goals);
}

class PocInterventionsGoalsData {
  final String patientCenteredGoal;
  final List<PocIgDiscipline> disciplines;
  const PocInterventionsGoalsData(this.patientCenteredGoal, this.disciplines);

  factory PocInterventionsGoalsData.fromJson(dynamic j) {
    final m = _m(j);
    return PocInterventionsGoalsData(_s(m['patientCenteredGoal']), [
      for (final d in _ml(m['disciplines']))
        PocIgDiscipline(
          _s(d['disciplineAbbreviation']),
          [for (final e in _ml(d['interventions'])) PocIgEntry.fromJson(e)],
          [for (final e in _ml(d['goals'])) PocIgEntry.fromJson(e)],
        ),
    ]);
  }
}

// ── Frequencies ──────────────────────────────────────────────────────────────

class PocFrequencySegment {
  final String text;
  final String startDate;
  const PocFrequencySegment(this.text, this.startDate);
}

class PocFrequencyData {
  final String discipline;
  final String order;
  final String effectiveDate;
  final String dischargeDate;
  final List<PocFrequencySegment> segments;
  const PocFrequencyData({
    required this.discipline,
    required this.order,
    required this.effectiveDate,
    required this.dischargeDate,
    required this.segments,
  });
}

class PocFrequenciesData {
  final List<PocFrequencyData> disciplines;
  const PocFrequenciesData(this.disciplines);

  /// Whether any discipline has a frequency.
  bool get hasAny => disciplines.any((d) =>
      d.order.trim().isNotEmpty ||
      d.segments.any((s) => s.text.trim().isNotEmpty));

  factory PocFrequenciesData.fromJson(dynamic j) {
    final m = _m(j);
    return PocFrequenciesData([
      for (final d in _ml(m['disciplines']))
        PocFrequencyData(
          discipline: _s(d['disciplineAbbreviation']),
          order: _s(d['order']),
          effectiveDate: _s(d['effectiveDate']),
          dischargeDate: _s(d['dischargeDate']),
          segments: [
            for (final s in _ml(d['segments']))
              PocFrequencySegment(_s(s['text']), _s(s['startDate'])),
          ],
        ),
    ]);
  }
}

// ── Medications and allergies ────────────────────────────────────────────────

class PocMedicationData {
  final int id;
  final String name;
  final String dose;
  final String frequency;
  final String route;
  final String indication;
  final String specialInstructions;
  final String startDate;
  final String pocStatus; // new | existing | changed
  final bool isHighRisk;
  final bool isPrn;
  final String status; // active | on_hold | discontinued
  /// YYYY-MM-DD when discontinued, else ''.
  final String discontinuedDate;
  /// Why it was discontinued ('' when not given).
  final String discontinuedReason;
  /// On hold: next_dose | number_of_doses | until_date ('' when not on hold).
  final String holdType;
  final int? holdDoses;
  /// YYYY-MM-DD for an until_date hold, else ''.
  final String holdUntilDate;
  /// same_regimen | changed_regimen ('' when not on hold).
  final String holdResumeType;
  /// When its name, dose or frequency last changed (ISO, '' when never): an
  /// order made before that no longer covers it.
  final String orderDueAt;
  /// The amount and type [dose] is made of ('' / null when the backend does
  /// not send them, or the dose is only text).
  final String doseAmount;
  final DoseType? doseType;
  /// The dose types this medication can have (empty when not sent).
  final List<DoseType> doseTypes;
  const PocMedicationData({
    required this.id,
    required this.name,
    required this.dose,
    required this.frequency,
    required this.route,
    required this.indication,
    required this.specialInstructions,
    required this.startDate,
    required this.pocStatus,
    required this.isHighRisk,
    required this.isPrn,
    required this.status,
    this.discontinuedDate = '',
    this.discontinuedReason = '',
    this.holdType = '',
    this.holdDoses,
    this.holdUntilDate = '',
    this.holdResumeType = '',
    this.orderDueAt = '',
    this.doseAmount = '',
    this.doseType,
    this.doseTypes = const [],
  });

  factory PocMedicationData.fromJson(Map<String, dynamic> m) => PocMedicationData(
        id: _i(m['id']) ?? 0,
        name: _s(m['name']),
        dose: _s(m['dose']),
        frequency: _s(m['frequency']),
        route: _s(m['route']),
        indication: _s(m['indication']),
        specialInstructions: _s(m['specialInstructions']),
        startDate: _s(m['startDate']),
        pocStatus: _s(m['pocStatus']),
        isHighRisk: _b(m['isHighRisk']),
        isPrn: _b(m['isPrn']),
        status: _s(m['status']),
        discontinuedDate: _s(m['discontinuedDate']),
        discontinuedReason: _s(m['reason']),
        holdType: _s(_m(m['hold'])['holdType']),
        holdDoses: _i(_m(m['hold'])['doses']),
        holdUntilDate: _s(_m(m['hold'])['untilDate']),
        holdResumeType: _s(_m(m['hold'])['resumeType']),
        orderDueAt: _s(m['orderDueAt']),
        doseAmount: _s(m['doseAmount']),
        doseType: DoseType.fromJson({'code': m['doseType']}),
        doseTypes: DoseType.listFrom(m['doseTypes']),
      );
}

/// GET /patient-medications?patientId=.
class PocMedicationList {
  final List<PocMedicationData> data;
  final String updatedAt;
  const PocMedicationList(this.data, this.updatedAt);

  factory PocMedicationList.fromJson(dynamic j) {
    final m = _m(j);
    return PocMedicationList(
      [for (final e in _ml(m['data'])) PocMedicationData.fromJson(e)],
      _s(m['updatedAt']),
    );
  }
}

class PocAllergyData {
  final int allergyId;
  final String allergen;
  final String reaction;
  final String startDate;
  final bool isNkfa;
  final PocSource source;
  const PocAllergyData({
    required this.allergyId,
    required this.allergen,
    required this.reaction,
    required this.startDate,
    required this.isNkfa,
    required this.source,
  });

  factory PocAllergyData.fromJson(Map<String, dynamic> m) => PocAllergyData(
        allergyId: _i(m['allergyId']) ?? 0,
        allergen: _s(m['allergen']),
        reaction: _s(m['reaction']),
        startDate: _s(m['startDate']),
        isNkfa: _b(m['isNkfa']),
        source: PocSource.fromJson(m['source']),
      );

  /// "Penicillin - rash" (just the allergen for NKA/NKFA).
  String get text => reaction.isEmpty || isNkfa ? allergen : '$allergen - $reaction';
}

/// One finding of GET /patient-medications/interactions.
class PocInteraction {
  /// duplicate | allergy | drug_drug | drug_food | drug_alcohol | drug_disease ...
  final String type;
  final String title;
  final String drugA;
  final String drugB;
  final String label;
  final String detail;

  /// contraindicated | severe | moderate | minor ('' when not sent).
  final String severity;

  /// How and why they interact, the risks, and how to manage them ('' when
  /// not sent: the check without a drug database has only [detail]).
  final String mechanism;
  final String effects;
  final String management;
  final String evidence;
  final String source;
  const PocInteraction({
    required this.type,
    required this.title,
    required this.drugA,
    required this.drugB,
    required this.label,
    required this.detail,
    this.severity = '',
    this.mechanism = '',
    this.effects = '',
    this.management = '',
    this.evidence = '',
    this.source = '',
  });

  factory PocInteraction.fromJson(Map<String, dynamic> m) => PocInteraction(
        type: _s(m['type']),
        title: _s(m['title']),
        drugA: _s(m['drugA']),
        drugB: _s(m['drugB']),
        label: _s(m['label']),
        detail: _s(m['detail']),
        severity: _s(m['severity']),
        mechanism: _s(m['mechanism']),
        effects: _s(m['effects']),
        management: _s(m['management']),
        evidence: _s(m['evidence']),
        source: _s(m['source']),
      );
}

/// How far an interaction check got. Nothing found means something only when
/// it is [complete].
enum InteractionCheckStatus { complete, incomplete, unavailable }

/// GET /patient-medications/interactions?details=true.
class PocInteractionCheck {
  final InteractionCheckStatus status;
  final List<PocInteraction> interactions;

  /// The medications and allergies that could not be checked.
  final List<String> notChecked;

  /// What was not checked, in the backend's words ('' when not sent).
  final String message;
  final String source;
  final String checkedAt;

  /// The answer of a backend without a drug database: a plain list, only
  /// duplicate therapy and allergies.
  final bool basic;
  const PocInteractionCheck({
    required this.status,
    required this.interactions,
    this.notChecked = const [],
    this.message = '',
    this.source = '',
    this.checkedAt = '',
    this.basic = false,
  });

  /// Throws a [FormatException] on anything else than a list or the new
  /// answer, so a broken one is never read as "nothing found".
  factory PocInteractionCheck.fromJson(dynamic j) {
    List<PocInteraction> read(List list) => [
          for (final e in list)
            if (e is Map)
              PocInteraction.fromJson(Map<String, dynamic>.from(e))
            else
              throw const FormatException('Not an interaction'),
        ];
    if (j is List) {
      return PocInteractionCheck(
          status: InteractionCheckStatus.complete, interactions: read(j), basic: true);
    }
    if (j is! Map) throw const FormatException('Not an interaction check');
    final list = j['interactions'];
    if (list != null && list is! List) throw const FormatException('Not a list of interactions');
    final names = j['notChecked'];
    final notChecked = [
      if (names is List)
        for (final e in names)
          if ((e is Map ? _s(e['name']) : _s(e)).isNotEmpty) e is Map ? _s(e['name']) : _s(e),
    ];
    return PocInteractionCheck(
      status: switch (_s(j['status'])) {
        // "complete" with something left out, or with no list, is not complete.
        'complete' when list is List && notChecked.isEmpty => InteractionCheckStatus.complete,
        'unavailable' => InteractionCheckStatus.unavailable,
        _ => InteractionCheckStatus.incomplete,
      },
      interactions: read(list is List ? list : const []),
      notChecked: notChecked,
      message: _s(j['message']),
      source: _s(_m(j['source'])['name']),
      checkedAt: _s(j['checkedAt']),
    );
  }
}

enum MedicationInfoStatus {
  available,

  /// The drug database has nothing on this medication.
  notFound,

  /// No drug database is connected (yet), or it does not answer.
  unavailable,
}

/// GET /patient-medications/:id/information: what the drug database says of a
/// medication. The "i" shows the sheet; the details popup shows
/// [classification] and [teaching].
class MedicationInformation {
  final MedicationInfoStatus status;
  final List<String> brandNames;
  final String classification;
  final String teaching;
  final String boxedWarning;

  /// '' when the database has no picture.
  final String imageUrl;
  final List<({String title, String text})> sections;
  final String sourceName;
  final String sourceUpdatedAt;

  /// The text the database asks to show with its content.
  final String disclaimer;
  const MedicationInformation({
    required this.status,
    this.brandNames = const [],
    this.classification = '',
    this.teaching = '',
    this.boxedWarning = '',
    this.imageUrl = '',
    this.sections = const [],
    this.sourceName = '',
    this.sourceUpdatedAt = '',
    this.disclaimer = '',
  });

  /// There is something to read on the sheet.
  bool get hasSheet =>
      status == MedicationInfoStatus.available && (sections.isNotEmpty || boxedWarning.isNotEmpty);

  factory MedicationInformation.fromJson(dynamic j) {
    final m = _m(j);
    final source = _m(m['source']);
    final brands = m['brandNames'];
    return MedicationInformation(
      status: switch (_s(m['status'])) {
        'available' => MedicationInfoStatus.available,
        'not_found' => MedicationInfoStatus.notFound,
        _ => MedicationInfoStatus.unavailable,
      },
      brandNames: [
        if (brands is List)
          for (final b in brands)
            if (_s(b).isNotEmpty) _s(b),
      ],
      classification: _s(m['classification']),
      teaching: _s(m['teaching']),
      boxedWarning: _s(m['boxedWarning']),
      imageUrl: _s(m['imageUrl']),
      sections: [
        for (final e in _ml(m['sections']))
          if (_s(e['text']).isNotEmpty) (title: _s(e['title']), text: _s(e['text'])),
      ],
      sourceName: _s(source['name']),
      sourceUpdatedAt: _s(source['updatedAt']),
      disclaimer: _s(source['disclaimer']),
    );
  }
}

// ── History and document ─────────────────────────────────────────────────────

class PocHistoryEntry {
  final String action;
  final String label;
  final String by;
  final String at;
  final String from;
  final String to;
  final String formName;
  const PocHistoryEntry({
    required this.action,
    required this.label,
    required this.by,
    required this.at,
    required this.from,
    required this.to,
    required this.formName,
  });

  factory PocHistoryEntry.fromJson(Map<String, dynamic> m) => PocHistoryEntry(
        action: _s(m['action']),
        label: _s(m['label']),
        by: _s(m['by']),
        at: _s(m['at']),
        from: _s(m['from']),
        to: _s(m['to']),
        formName: _s(m['formName']),
      );

  static List<PocHistoryEntry> listFrom(dynamic j) =>
      [for (final e in _ml(j)) PocHistoryEntry.fromJson(e)];
}

/// kind: sub | line | bullet | field | note.
class PocDocBlock {
  final String kind;
  final String text;
  final String value;
  const PocDocBlock(this.kind, this.text, this.value);
}

class PocDocSection {
  final String key;
  final String title;
  final List<PocDocBlock> blocks;
  const PocDocSection(this.key, this.title, this.blocks);
}

/// GET /plan-of-care/patient/{id}/document.
class PocDocument {
  final String firstName;
  final String lastName;
  final String gender;
  final String dob;
  final String medicareId;
  final String hiClaimNo;
  final String mrn;
  final String certFrom;
  final String certTo;
  final String signedReceivedDate;
  final List<PocDocSection> sections;
  const PocDocument({
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.dob,
    required this.medicareId,
    required this.hiClaimNo,
    required this.mrn,
    required this.certFrom,
    required this.certTo,
    required this.signedReceivedDate,
    required this.sections,
  });

  factory PocDocument.fromJson(dynamic j) {
    final m = _m(j);
    final p = _m(m['patient']);
    final c = _m(m['certificationPeriod']);
    return PocDocument(
      firstName: _s(p['firstName']),
      lastName: _s(p['lastName']),
      gender: _s(p['gender']),
      dob: _s(p['dob']),
      medicareId: _s(p['medicareId']),
      hiClaimNo: _s(p['hiClaimNo']),
      mrn: _s(p['mrn']),
      certFrom: _s(c['from']),
      certTo: _s(c['to']),
      signedReceivedDate: _s(m['physicianSignedReceivedDate']),
      sections: [
        for (final s in _ml(m['sections']))
          PocDocSection(_s(s['key']), _s(s['title']), [
            for (final b in _ml(s['blocks']))
              PocDocBlock(_s(b['kind']), _s(b['text']), _s(b['value'])),
          ]),
      ],
    );
  }
}
