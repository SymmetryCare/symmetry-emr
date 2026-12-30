// Plan of Care order status (GET /plan-of-care/patient/{id}/order-status):
// which changes on the Plan of Care still need a Physician Order, and each
// other item's latest order. Every section except Medications and Allergies,
// which have their own. Pure (no widgets, no API) so it can be tested on the VM.

/// The Plan of Care sections whose changes are ordered here, by backend key.
const Map<String, String> kPocOrderSections = {
  'eligibility': 'Eligibility',
  'diagnosis': 'Diagnosis',
  'dme-supplies': 'DME/Supplies',
  'safety-measures': 'Safety Measures',
  'nutritional-requirements': 'Nutritional Requirements',
  'functional-limitations': 'Functional Limitations',
  'activities-permitted': 'Activities Permitted',
  'mental-status': 'Mental Status',
  'prognosis': 'Prognosis',
  'interventions-goals': 'Interventions/Goals',
  'advance-directives': 'Advance Directives',
  'rehab-potential': 'Rehab Potential',
  'discharge-planning': 'Discharge Planning',
};

/// The Physician Order's Plan of Care choices -> the section each one opens.
/// "Allergies" is not here: it opens Edit Allergies.
const Map<String, String> _sectionOfOrderOption = {
  'activities permitted': 'activities-permitted',
  'advance directive': 'advance-directives',
  'advance directives': 'advance-directives',
  'diagnosis': 'diagnosis',
  'discharge planning': 'discharge-planning',
  'dme': 'dme-supplies',
  'supplies': 'dme-supplies',
  'dme/supplies': 'dme-supplies',
  'eligibility': 'eligibility',
  'functional limitations': 'functional-limitations',
  'goals': 'interventions-goals',
  'interventions': 'interventions-goals',
  'mental status': 'mental-status',
  'nutritional requirements': 'nutritional-requirements',
  'prognosis': 'prognosis',
  'rehab potential': 'rehab-potential',
  'safety measures': 'safety-measures',
};

/// The section a Plan of Care choice of the order opens; null for none.
String? pocSectionOfOrderOption(String label) =>
    _sectionOfOrderOption[label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase()];

/// Eligibility has no item ids: its two tables use these as their itemKey.
const String kPocHomeboundKey = 'homebound';
const String kPocFaceToFaceKey = 'face-to-face';

/// One change on the Plan of Care that is in no Physician Order yet.
class PocChange {
  const PocChange({
    required this.changeId,
    required this.section,
    required this.itemKey,
    required this.text,
    this.kind = 'new',
  });

  final int changeId;

  /// A key of [kPocOrderSections].
  final String section;

  /// The row it is about: the item's id, or [kPocHomeboundKey]...
  final String itemKey;
  final String text;

  /// new / changed / removed.
  final String kind;

  bool get removed => kind == 'removed';

  String get sectionLabel => kPocOrderSections[section] ?? section;

  String get kindLabel => switch (kind) {
        'removed' => 'Removed',
        'changed' => 'Changed',
        _ => 'New',
      };
}

/// The latest order of a Plan of Care item. Without [patientFormId] it came
/// with the plan of care itself, so there is no order form to open.
class PocItemOrder {
  const PocItemOrder({this.patientFormId, this.createdAt});

  final int? patientFormId;
  final DateTime? createdAt;

  /// "Order created 12/21/2026".
  String get label {
    final d = createdAt;
    if (d == null) return 'Order created';
    String two(int n) => n.toString().padLeft(2, '0');
    final local = d.toLocal();
    return 'Order created ${two(local.month)}/${two(local.day)}/${local.year}';
  }
}

class PocOrderStatus {
  const PocOrderStatus({this.needsOrder = const [], this.ordered = const {}});

  final List<PocChange> needsOrder;

  /// By (section, itemKey).
  final Map<(String, String), PocItemOrder> ordered;

  bool needs(String section, String itemKey) =>
      needsOrder.any((c) => c.section == section && c.itemKey == itemKey);

  PocItemOrder? orderOf(String section, String itemKey) => ordered[(section, itemKey)];

  List<PocChange> inSection(String section) =>
      [for (final c in needsOrder) if (c.section == section) c];

  factory PocOrderStatus.fromJson(Object? data) {
    if (data is! Map) return const PocOrderStatus();
    final needs = data['needsOrder'];
    final ordered = data['ordered'];
    return PocOrderStatus(
      needsOrder: [
        if (needs is List)
          for (final e in needs)
            if (e is Map && e['changeId'] is num && kPocOrderSections.containsKey(e['section']))
              PocChange(
                changeId: (e['changeId'] as num).toInt(),
                section: '${e['section']}',
                itemKey: '${e['itemKey'] ?? ''}',
                text: '${e['text'] ?? ''}',
                kind: '${e['kind'] ?? 'new'}',
              ),
      ],
      ordered: {
        if (ordered is List)
          for (final e in ordered)
            if (e is Map && e['itemKey'] != null)
              ('${e['section']}', '${e['itemKey']}'): PocItemOrder(
                patientFormId: (e['patientFormId'] as num?)?.toInt(),
                createdAt: DateTime.tryParse('${e['createdAt']}'),
              ),
      },
    );
  }
}
