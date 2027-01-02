// Pure rules of the Add Medications popup (no widgets, no API), so they can be
// tested on the VM. Backend: POST /patient-medications (Existing / New) and
// PATCH /patient-medications/:id (Changed).
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';

enum MedicationStatusType { existing, new_, changed, discontinued }

/// Choices of the Frequency dropdown. The backend stores frequency as plain
/// text, so the picked label is sent as it is (no backend list or change).
const List<String> kMedicationFrequencies = [
  'Daily',
  'Twice per day',
  'Three times per day',
  'Four times per day',
  'Every morning',
  'Every afternoon',
  'Every night at bedtime',
  'Every other day',
  'Weekly',
  'PRN/As Needed',
];

/// What the clinician typed in the popup.
class MedicationForm {
  final String name;
  final String startDate; // MM/DD/YYYY
  final String endDate; // MM/DD/YYYY

  /// The Dose box: an amount ("1", "1-2") or an instruction ("per sliding scale").
  final String dose;

  /// Picked in the dropdown next to it.
  final DoseType? doseType;

  /// The dose types the dropdown offers (empty: any).
  final List<DoseType> doseTypes;
  final String frequency;
  final String indication;
  final String specialInstructions;
  final bool purpose;
  final bool directions;
  final bool sideEffects;

  const MedicationForm({
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.dose,
    this.doseType,
    this.doseTypes = const [],
    required this.frequency,
    required this.indication,
    this.specialInstructions = '',
    this.purpose = false,
    this.directions = false,
    this.sideEffects = false,
  });
}

/// "MM/DD/YYYY" -> "YYYY-MM-DD" (what the backend takes); null when not a real date.
String? isoFromUsDate(String us) {
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(us.trim());
  if (m == null) return null;
  final mo = int.parse(m.group(1)!), d = int.parse(m.group(2)!), y = int.parse(m.group(3)!);
  final dt = DateTime.utc(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return '${y.toString().padLeft(4, '0')}-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
}

/// "YYYY-MM-DD…" -> "MM/DD/YYYY"; '' when it is not a date.
String usFromIsoDate(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso.trim());
  if (m == null) return '';
  return '${m.group(2)}/${m.group(3)}/${m.group(1)}';
}

/// The dose [f] stands for: its text ("2 tablets") and, unless it is only text,
/// the amount and type it is made of. The amount box also takes "10 mg" typed
/// in full. A dose equal to [savedDose] keeps that text, so re-writing "1 Tablet"
/// as "1 tablet" is never a change.
({String text, String? amount, DoseType? type}) medicationDose(MedicationForm f,
    {String? savedDose}) {
  final typed = f.dose.trim();
  final written = parseDose(typed);
  final amount = doseAmountOf(typed) ?? written?.amount;
  final type = amount == null ? null : f.doseType ?? written?.type;
  final text = amount == null || type == null ? typed : doseText(amount, type);
  final same = savedDose != null && sameDose(text, savedDose);
  return (
    text: same ? savedDose.trim() : text,
    amount: type == null ? null : amount,
    type: type,
  );
}

/// The problem with the dose, or null. A changed medication may keep the dose
/// it was saved with ([savedDose]), whatever it looks like.
String? doseProblem(MedicationForm f, {String? savedDose}) {
  final typed = f.dose.trim();
  if (typed.isEmpty) return null; // listed with the missing fields
  if (savedDose != null && medicationDose(f).text == savedDose.trim()) return null;
  final written = parseDose(typed);
  final amount = doseAmountOf(typed) ?? written?.amount;
  if (amount == null) {
    // An instruction. With a type picked, "1 tab" is a number written wrong.
    return f.doseType != null && typed.contains(RegExp(r'\d'))
        ? 'Enter the dose as a number, for example 1, 0.5 or 1-2.'
        : null;
  }
  if (!doseAmountIsPositive(amount)) return 'The dose must be more than 0.';
  if (written != null) {
    final offered = f.doseTypes.isEmpty || f.doseTypes.contains(written.type);
    if (!offered || (f.doseType != null && f.doseType != written.type)) {
      return 'Enter only the number in Dose and choose its type from the list.';
    }
    return null;
  }
  return f.doseType == null ? 'Choose the dose type.' : null;
}

/// The problem with the form, or null when it can be saved. A new medication
/// needs every starred field; a change keeps the dates it has when left blank.
/// End Date is optional (long-term medications have none).
/// TODO: require End Date when the medication is an antibiotic, once the form
/// can tell (no antibiotic flag or drug class yet).
String? medicationFormError(MedicationForm f, MedicationStatusType status,
    {int? changingId, String? savedDose}) {
  if (status == MedicationStatusType.discontinued) {
    if (changingId == null) return 'Tick the one current medication you are discontinuing.';
    if (f.endDate.trim().isEmpty) return 'Enter End Date (the day it stops).';
    if (isoFromUsDate(f.endDate) == null) return 'End Date must be MM/DD/YYYY.';
    return null;
  }
  if (status == MedicationStatusType.changed && changingId == null) {
    return 'Tick the one current medication you are changing.';
  }
  final missing = <String>[
    if (f.name.trim().isEmpty) 'Medication',
    if (status != MedicationStatusType.changed && f.startDate.trim().isEmpty) 'Start Date',
    if (f.dose.trim().isEmpty) 'Dose',
    if (f.frequency.trim().isEmpty) 'Frequency',
    if (f.indication.trim().isEmpty) 'Indication',
  ];
  if (missing.isNotEmpty) return 'Enter ${missing.join(', ')}.';
  final dose = doseProblem(f, savedDose: savedDose);
  if (dose != null) return dose;
  final start = f.startDate.trim().isEmpty ? null : isoFromUsDate(f.startDate);
  final end = f.endDate.trim().isEmpty ? null : isoFromUsDate(f.endDate);
  if (f.startDate.trim().isNotEmpty && start == null) return 'Start Date must be MM/DD/YYYY.';
  if (f.endDate.trim().isNotEmpty && end == null) return 'End Date must be MM/DD/YYYY.';
  if (start != null && end != null && end.compareTo(start) < 0) {
    return 'End Date is before Start Date.';
  }
  return null;
}

/// The request body. Medication Understanding boxes that are ticked are
/// recorded as reviewed with the patient; unticked ones are left out.
/// - [savedDose]: the dose of the medication being changed.
/// - [doseFields]: the backend knows dose types, so the amount, the type and
///   the medication's id ([rxcui], only when adding) are sent too. `dose` is
///   always sent as text.
Map<String, dynamic> medicationBody(MedicationForm f, MedicationStatusType status,
    {required int ptId, String? savedDose, bool doseFields = false, String? rxcui}) {
  final dose = medicationDose(f, savedDose: savedDose);
  final type = dose.type;
  const reviewed = 'Reviewed with patient';
  final start = f.startDate.trim().isEmpty ? null : isoFromUsDate(f.startDate);
  final end = f.endDate.trim().isEmpty ? null : isoFromUsDate(f.endDate);
  return {
    if (status != MedicationStatusType.changed) 'patientId': ptId,
    if (status != MedicationStatusType.changed)
      'pocStatus': status == MedicationStatusType.existing ? 'existing' : 'new',
    'name': f.name.trim(),
    'dose': dose.text,
    if (doseFields && type != null) 'doseAmount': dose.amount,
    if (doseFields && type != null) 'doseType': type.code,
    if (doseFields && rxcui != null && status != MedicationStatusType.changed) 'rxcui': rxcui,
    'frequency': f.frequency.trim(),
    'indication': f.indication.trim(),
    if (start != null) 'startDate': start,
    if (end != null) 'endDate': end,
    if (f.specialInstructions.trim().isNotEmpty) 'specialInstructions': f.specialInstructions.trim(),
    if (f.purpose) 'purpose': reviewed,
    if (f.directions) 'directionsForUse': reviewed,
    if (f.sideEffects) 'sideEffects': reviewed,
  };
}

/// A medication's physician order: when it was made and the Physician Order
/// form (patientFormId) it is in, when known.
class MedicationOrderInfo {
  const MedicationOrderInfo({this.patientFormId, this.createdAt, this.type = ''});

  final int? patientFormId;
  final DateTime? createdAt;

  /// medication_add, medication_change, …
  final String type;

  /// "Order created 12/18/2026".
  String get label {
    final d = createdAt;
    if (d == null) return 'Order created';
    String two(int n) => n.toString().padLeft(2, '0');
    final local = d.toLocal();
    return 'Order created ${two(local.month)}/${two(local.day)}/${local.year}';
  }
}

/// Each medication's latest order, from the physician order rows (newest
/// first, as GET /physician-orders returns them). Only rows written in a
/// Physician Order form are orders; a row with no form only notes that a
/// change after the plan was signed needs one. The backend leaves out the
/// rows of a deleted order, so its medications need an order again.
Map<int, MedicationOrderInfo> medicationOrdersFrom(List<dynamic> rows) {
  final out = <int, MedicationOrderInfo>{};
  for (final e in rows) {
    if (e is! Map || !'${e['type']}'.startsWith('medication_')) continue;
    final id = e['relatedId'];
    final form = e['patientFormId'];
    if (id is! num || form is! num || form <= 0 || out.containsKey(id.toInt())) continue;
    out[id.toInt()] = MedicationOrderInfo(
      patientFormId: form.toInt(),
      createdAt: DateTime.tryParse('${e['createdAt']}'),
      type: '${e['type']}',
    );
  }
  return out;
}

/// The order that still covers [m]: one made after its name, dose or
/// frequency last changed (5.1.4). Null when it has none.
/// - [orderedHere]: ordered with Create Order in this popup: covered.
/// - [changedHere]: changed in this popup (name, dose or frequency), so an
///   older order no longer covers it, even before the list reloads.
/// - A medication marked "changed" whose latest order is the one made when
///   it was added needs a new order too. A later order of another kind
///   (change, hold, discontinue) still covers it.
MedicationOrderInfo? orderCovering(PocMedicationData m, Map<int, MedicationOrderInfo> orders,
    {Set<int> changedHere = const {}, Set<int> orderedHere = const {}}) {
  final order = orders[m.id];
  if (order == null) return null;
  if (orderedHere.contains(m.id)) return order;
  if (changedHere.contains(m.id)) return null;
  if (m.pocStatus == 'changed' && order.type == 'medication_add') {
    return null;
  }
  final due = DateTime.tryParse(m.orderDueAt);
  final made = order.createdAt;
  if (due == null || made == null) return order;
  return made.isBefore(due) ? null : order;
}

/// Changed: whether the edit changes what the physician orders (name, dose or
/// frequency). End date, indication, special instructions and medication
/// understanding do not need a new order.
bool changeNeedsOrder(PocMedicationData m, MedicationForm f) =>
    f.name.trim() != m.name.trim() ||
    !sameDose(medicationDose(f).text, m.dose) ||
    f.frequency.trim() != m.frequency.trim();

/// Trash (5.1.5): a New or Existing medication with no order (added by
/// mistake). Once it has an order the way out is Discontinue; if the order is
/// deleted, it can be deleted again. A Changed one keeps its history.
bool canDeleteMedication(PocMedicationData m, Map<int, MedicationOrderInfo> orders) =>
    (m.pocStatus == 'new' || m.pocStatus == 'existing') &&
    m.status != 'discontinued' &&
    orders[m.id] == null;

/// Create Order with ticked medications that already have an order: which
/// ones, so the user knows ("Vitamin D3 already has an order (12/18/2026).").
String alreadyOrderedMessage(
    List<PocMedicationData> meds, Map<int, MedicationOrderInfo> orders) {
  final names = [
    for (final m in meds)
      '${m.name}${orders[m.id]?.createdAt == null ? '' : ' (${orders[m.id]!.label.replaceFirst('Order created ', '')})'}'
  ];
  return '${names.join(', ')} already ${names.length == 1 ? 'has' : 'have'} an order. '
      'See it in the chart under Physician Orders.';
}

/// The badge of a medication's Plan of Care status: NEW / CHANGED / EXISTING.
String medicationTagLabel(String pocStatus) => switch (pocStatus) {
      'new' => 'NEW',
      'changed' => 'CHANGED',
      'existing' => 'EXISTING',
      _ => '',
    };

/// Any medication added (Existing, New, Changed or Discontinued) with no
/// order covering it (2.1.1, 12/23 to-do: Existing too).
/// [changedHere] / [orderedHere]: see [orderCovering].
bool medicationNeedsOrder(PocMedicationData m, Map<int, MedicationOrderInfo> orders,
        {Set<int> changedHere = const {}, Set<int> orderedHere = const {}}) =>
    (m.pocStatus == 'existing' ||
        m.pocStatus == 'new' ||
        m.pocStatus == 'changed' ||
        m.status == 'discontinued') &&
    orderCovering(m, orders, changedHere: changedHere, orderedHere: orderedHere) == null;

/// The medications whose CURRENT version has a physician order (see
/// [orderCovering]); one ordered in this popup counts even before the list
/// reloads with its order.
Set<int> currentlyOrdered(
  List<PocMedicationData> meds,
  Map<int, MedicationOrderInfo> orders, {
  Set<int> changedHere = const {},
  Set<int> orderedHere = const {},
}) =>
    {
      for (final m in meds)
        if (orderedHere.contains(m.id) ||
            orderCovering(m, orders, changedHere: changedHere, orderedHere: orderedHere) != null)
          m.id
    };

/// A medication added, changed or discontinued in the popup that is not on
/// the patient yet: it is written only when Create Order is clicked, so
/// cancelling leaves the patient's medications as they were (client,
/// 2027-01-02).
class MedicationDraft {
  const MedicationDraft({required this.kind, required this.shown, required this.body});

  /// new_, changed or discontinued.
  final MedicationStatusType kind;

  /// How the list shows it. A new one has an id below 0 until it is saved.
  final PocMedicationData shown;

  /// What is sent: the POST / PATCH body, or `{date}` to discontinue.
  final Map<String, dynamic> body;

  bool get isNew => kind == MedicationStatusType.new_;

  /// "Lasix (changed)", for the warning before leaving.
  String get label => '${shown.name} (${switch (kind) {
        MedicationStatusType.discontinued => 'discontinued',
        MedicationStatusType.changed => 'changed',
        _ => 'new',
      }})';
}

/// [listed] with the drafts in place: a changed or discontinued medication
/// as it will be, and the new ones at the end.
List<PocMedicationData> withDrafts(
        List<PocMedicationData> listed, Map<int, MedicationDraft> drafts) =>
    [
      for (final m in listed) drafts[m.id]?.shown ?? m,
      for (final d in drafts.values)
        if (d.isNew) d.shown,
    ];

/// The form as a medication of the list. [base]: the medication being
/// changed; what the form leaves blank stays as it was there.
PocMedicationData draftMedication(MedicationForm f,
    {required int id, required String pocStatus, PocMedicationData? base, String? savedDose}) {
  final dose = medicationDose(f, savedDose: savedDose);
  String or(String typed, String? was) => typed.trim().isEmpty ? was ?? '' : typed.trim();
  return PocMedicationData(
    id: id,
    name: f.name.trim(),
    dose: dose.text,
    frequency: f.frequency.trim(),
    route: base?.route ?? '',
    indication: f.indication.trim(),
    specialInstructions: or(f.specialInstructions, base?.specialInstructions),
    startDate: or(isoFromUsDate(f.startDate) ?? '', base?.startDate),
    pocStatus: pocStatus,
    isHighRisk: base?.isHighRisk ?? false,
    isPrn: base?.isPrn ?? false,
    status: base?.status ?? 'active',
    orderDueAt: base?.orderDueAt ?? '',
    doseAmount: dose.amount ?? '',
    doseType: dose.type,
    doseTypes: f.doseTypes,
  );
}

/// [m] stopped, as the list shows it until its order is made.
PocMedicationData discontinuedMedication(PocMedicationData m) => PocMedicationData(
      id: m.id,
      name: m.name,
      dose: m.dose,
      frequency: m.frequency,
      route: m.route,
      indication: m.indication,
      specialInstructions: m.specialInstructions,
      startDate: m.startDate,
      pocStatus: m.pocStatus,
      isHighRisk: m.isHighRisk,
      isPrn: m.isPrn,
      status: 'discontinued',
    );

/// The body of a draft edited again: the new answers over the earlier ones.
/// The dose's amount and type go with its text, never with an older one.
Map<String, dynamic> mergeDraftBody(Map<String, dynamic>? earlier, Map<String, dynamic> body) => {
      for (final e in (earlier ?? const <String, dynamic>{}).entries)
        if (e.key != 'doseAmount' && e.key != 'doseType') e.key: e.value,
      ...body,
    };

/// After Save keeps a medication in the popup for its order.
String draftMedicationMessage(MedicationDraft d) => switch (d.kind) {
      MedicationStatusType.discontinued =>
        '${d.shown.name} will be discontinued when you click Create Order.',
      MedicationStatusType.changed =>
        '${d.shown.name} will be changed when you click Create Order.',
      _ => '${d.shown.name} will be added when you click Create Order.',
    };

/// What closing the popup would lose, or null when it may just close.
/// - [drafts]: added, changed or discontinued here, with no order made.
/// - [typed]: the form holds something not saved.
/// - [savedNoOrder]: names already saved here whose order failed; they stay.
String? leaveMedicationsWarning({
  Iterable<MedicationDraft> drafts = const [],
  bool typed = false,
  List<String> savedNoOrder = const [],
}) {
  final names = [for (final d in drafts) d.label];
  final more = names.length - 5;
  final lines = [
    if (names.isNotEmpty)
      'No order was created, so this information will be lost: '
          '${names.take(5).join(', ')}${more > 0 ? ' and $more more' : ''}.',
    if (typed)
      names.isEmpty
          ? 'The medication information you entered will be lost.'
          : 'What you entered in the form will be lost too.',
    if (savedNoOrder.isNotEmpty)
      '${savedNoOrder.join(', ')} ${savedNoOrder.length == 1 ? 'is' : 'are'} already saved '
          'and still ${savedNoOrder.length == 1 ? 'needs' : 'need'} an order.',
  ];
  return lines.isEmpty ? null : lines.join('\n');
}

/// The listed medications that show Needs order.
List<int> medicationsNeedingOrder(
        List<PocMedicationData> listed, Map<int, MedicationOrderInfo> orders,
        {Set<int> changedHere = const {}, Set<int> orderedHere = const {}}) =>
    [
      for (final m in listed)
        if (medicationNeedsOrder(m, orders, changedHere: changedHere, orderedHere: orderedHere))
          m.id
    ];

/// The ones of [medicationsNeedingOrder] the warning before leaving names:
/// New, Changed and Discontinued. Existing ones show Needs order too (2.1.1)
/// but may be left without one (user choice, 2026-12-24).
List<int> medicationsToWarnAbout(
        List<PocMedicationData> listed, Map<int, MedicationOrderInfo> orders,
        {Set<int> changedHere = const {}, Set<int> orderedHere = const {}}) =>
    [
      for (final m in listed)
        if (m.pocStatus != 'existing' || m.status == 'discontinued')
          if (medicationNeedsOrder(m, orders, changedHere: changedHere, orderedHere: orderedHere))
            m.id
    ];

/// The physician order raised for a medication: its type and one-line summary.
({String type, String summary}) medicationOrder(PocMedicationData m) {
  final changed = m.pocStatus == 'changed';
  final what = [m.name, m.dose, m.frequency].where((s) => s.trim().isNotEmpty).join(', ');
  return (type: changed ? 'medication_change' : 'medication_add', summary: '${changed ? 'Change' : 'Add'} $what');
}

/// The patient's medications the popup lists on the left: discontinued ones
/// left out, except those discontinued in this popup ([keep], with their last
/// known data) so an order can be made for them.
List<PocMedicationData> currentMedications(List<PocMedicationData> all,
    {Map<int, PocMedicationData> keep = const {}}) {
  final listed = [for (final m in all) if (m.status != 'discontinued') m];
  return [
    ...listed,
    for (final k in keep.values)
      if (!listed.any((m) => m.id == k.id))
        all.where((m) => m.id == k.id).firstOrNull ?? k,
  ];
}

/// Under Current Medications when Add Medications is opened from a
/// Physician Order (instead of Create Order).
const String kFromOrderNote =
    'Opened from this Physician Order: medications saved here are written in it. Close to go back to it.';

/// The message after a medication is saved in Add Medications. From a
/// Physician Order it never asks for another order. A change that leaves
/// name, dose and frequency alone ([changeNeedsOrder] false) needs none.
String savedMedicationMessage({
  required bool discontinued,
  required bool changed,
  required bool existing,
  bool fromOrder = false,
  bool changeNeedsOrder = true,
}) {
  if (changed && !discontinued && !changeNeedsOrder) {
    return 'Medication updated (no new order needed).';
  }
  final what = discontinued
      ? 'Medication discontinued.'
      : changed
          ? 'Medication changed.'
          : 'Medication added.';
  if (fromOrder || (existing && !discontinued && !changed)) return what;
  return '$what Create Order for it.';
}

/// Asked before deleting a pending Physician Order (5.3.2).
const String kDeleteOrderQuestion =
    'Delete this Physician Order? Everything it added is deleted too '
    '(medications, allergies, diagnoses, interventions and other Plan of Care '
    'changes) and what it changed '
    'is put back, whichever screen it was done on. Visits still waiting for '
    'its signature are cancelled, and visits it cancelled come back.';

/// After deleting a Physician Order: what it took back, from the
/// backend's { medications, allergies, diagnoses, interventions, planOfCare }
/// counts (planOfCare: the changes in the other Plan of Care sections).
String orderDeletedMessage(Map<String, int> undone) {
  String part(String key, String one, String many) {
    final n = undone[key] ?? 0;
    return n == 0 ? '' : '$n ${n == 1 ? one : many}';
  }

  final parts = [
    part('medications', 'medication', 'medications'),
    part('allergies', 'allergy', 'allergies'),
    part('diagnoses', 'diagnosis', 'diagnoses'),
    part('interventions', 'intervention', 'interventions'),
    part('planOfCare', 'other Plan of Care change', 'other Plan of Care changes'),
  ].where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'Physician Order deleted.';
  return 'Physician Order deleted, with what it added or changed: ${parts.join(', ')}.';
}
