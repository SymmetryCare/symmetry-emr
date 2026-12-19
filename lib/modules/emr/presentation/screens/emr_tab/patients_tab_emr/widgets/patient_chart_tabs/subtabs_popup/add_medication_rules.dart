// Pure rules of the Add Medications popup (no widgets, no API), so they can be
// tested on the VM. Backend: POST /patient-medications (Existing / New) and
// PATCH /patient-medications/:id (Changed).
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
  final String dose;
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

/// The problem with the form, or null when it can be saved. A new medication
/// needs every starred field; a change keeps the dates it has when left blank.
/// End Date is optional (long-term medications have none).
/// TODO: require End Date when the medication is an antibiotic, once the form
/// can tell (no antibiotic flag or drug class yet).
String? medicationFormError(MedicationForm f, MedicationStatusType status, {int? changingId}) {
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
Map<String, dynamic> medicationBody(MedicationForm f, MedicationStatusType status, {required int ptId}) {
  const reviewed = 'Reviewed with patient';
  final start = f.startDate.trim().isEmpty ? null : isoFromUsDate(f.startDate);
  final end = f.endDate.trim().isEmpty ? null : isoFromUsDate(f.endDate);
  return {
    if (status != MedicationStatusType.changed) 'patientId': ptId,
    if (status != MedicationStatusType.changed)
      'pocStatus': status == MedicationStatusType.existing ? 'existing' : 'new',
    'name': f.name.trim(),
    'dose': f.dose.trim(),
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
    return 'Order created ${two(d.month)}/${two(d.day)}/${d.year}';
  }
}

/// Each medication's latest order, from the physician order rows (newest
/// first, as GET /physician-orders returns them).
Map<int, MedicationOrderInfo> medicationOrdersFrom(List<dynamic> rows) {
  final out = <int, MedicationOrderInfo>{};
  for (final e in rows) {
    if (e is! Map || !'${e['type']}'.startsWith('medication_')) continue;
    final id = e['relatedId'];
    if (id is! num || out.containsKey(id.toInt())) continue;
    final form = e['patientFormId'];
    out[id.toInt()] = MedicationOrderInfo(
      patientFormId: form is num && form > 0 ? form.toInt() : null,
      createdAt: DateTime.tryParse('${e['createdAt']}')?.toLocal(),
      type: '${e['type']}',
    );
  }
  return out;
}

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

/// A new, changed or discontinued medication with no physician order yet.
/// The medications whose CURRENT version has a physician order. An order
/// made before a change doesn't cover the change: Save only saves, and the
/// medication shows *Needs Order until Create Order makes a new one.
/// - [orderedHere]: ordered with Create Order in this popup.
/// - [changedHere]: added, changed or discontinued in this popup; an older
///   order no longer counts for them.
/// - A medication marked "changed" whose latest order is not a change order
///   (it was only ordered when added) needs a new order too.
Set<int> currentlyOrdered(
  List<PocMedicationData> meds,
  Map<int, MedicationOrderInfo> orders, {
  Set<int> changedHere = const {},
  Set<int> orderedHere = const {},
}) =>
    {
      for (final m in meds)
        if (orderedHere.contains(m.id) ||
            (!changedHere.contains(m.id) &&
                orders[m.id] != null &&
                !(m.pocStatus == 'changed' &&
                    orders[m.id]!.type.isNotEmpty &&
                    orders[m.id]!.type != 'medication_change')))
          m.id
    };

bool medicationNeedsOrder(PocMedicationData m, Set<int> orderedIds) =>
    (m.pocStatus == 'new' || m.pocStatus == 'changed' || m.status == 'discontinued') &&
    !orderedIds.contains(m.id);

/// Shown when the popup is closed with medication changes that have no order.
const String kMedicationOrderNeeded =
    'Create an order for the medication changes before leaving.';

/// The medications added, changed or discontinued in this popup that still
/// have no physician order: while there are any, the popup stays open.
List<int> unorderedChanges(
        List<PocMedicationData> listed, Set<int> touched, Set<int> orderedIds) =>
    [
      for (final m in listed)
        if (touched.contains(m.id) && medicationNeedsOrder(m, orderedIds)) m.id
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
    'Opened from this Physician Order. Close to go back to it.';

/// The message after a medication is saved in Add Medications. From a
/// Physician Order it never asks for another order.
String savedMedicationMessage({
  required bool discontinued,
  required bool changed,
  required bool existing,
  bool fromOrder = false,
}) {
  final what = discontinued
      ? 'Medication discontinued.'
      : changed
          ? 'Medication changed.'
          : 'Medication added.';
  if (fromOrder || (existing && !discontinued && !changed)) return what;
  return '$what Create Order for it.';
}
