// Edit Allergies' order status (GET /patient-allergies/order-status), like
// Add Medications: which allergies need an order and each other allergy's
// latest order. Pure (no widgets, no API) so it can be tested on the VM.

/// An allergy added, changed or removed since its last order.
class AllergyNeedingOrder {
  const AllergyNeedingOrder({
    required this.allergyId,
    required this.allergen,
    this.reaction = '',
    this.kind = 'new',
    this.ended = false,
    this.hasOrder = false,
  });

  final int allergyId;
  final String allergen;
  final String reaction;

  /// new / changed / removed.
  final String kind;

  /// Removed (ended): it is not in Current Allergies, but is listed so its
  /// removal can be ordered.
  final bool ended;

  /// Already in a Physician Order (changed since).
  final bool hasOrder;
}

/// An allergy's latest Physician Order.
class AllergyOrderInfo {
  const AllergyOrderInfo({required this.patientFormId, this.createdAt});

  final int patientFormId;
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

class AllergyOrderStatus {
  const AllergyOrderStatus({this.needsOrder = const [], this.ordered = const {}});

  final List<AllergyNeedingOrder> needsOrder;

  /// By allergyId.
  final Map<int, AllergyOrderInfo> ordered;

  bool needs(int allergyId) => needsOrder.any((n) => n.allergyId == allergyId);

  /// Whether the allergy is in a Physician Order (shown as ordered, or changed
  /// since its order). Removing it then ends it; one never ordered is deleted.
  bool hasOrder(int allergyId) =>
      ordered.containsKey(allergyId) || needsOrder.any((n) => n.allergyId == allergyId && n.hasOrder);

  /// Removed allergies whose removal still needs an order.
  List<AllergyNeedingOrder> get removedNeedingOrder => [for (final n in needsOrder) if (n.ended) n];

  factory AllergyOrderStatus.fromJson(Object? data) {
    if (data is! Map) return const AllergyOrderStatus();
    final needs = data['needsOrder'];
    final ordered = data['ordered'];
    return AllergyOrderStatus(
      needsOrder: [
        if (needs is List)
          for (final e in needs)
            if (e is Map && e['allergyId'] is num)
              AllergyNeedingOrder(
                allergyId: (e['allergyId'] as num).toInt(),
                allergen: '${e['allergen'] ?? ''}',
                reaction: e['reaction'] == null ? '' : '${e['reaction']}',
                kind: '${e['kind'] ?? 'new'}',
                ended: e['ended'] == true,
                hasOrder: e['hasOrder'] == true,
              ),
      ],
      ordered: {
        if (ordered is List)
          for (final e in ordered)
            if (e is Map && e['allergyId'] is num && e['patientFormId'] is num)
              (e['allergyId'] as num).toInt(): AllergyOrderInfo(
                patientFormId: (e['patientFormId'] as num).toInt(),
                createdAt: DateTime.tryParse('${e['createdAt']}'),
              ),
      },
    );
  }
}

/// Create Order with ticked allergies: the ones to order (those that need
/// one), or why there are none.
({List<int> ids, String? problem}) allergiesToOrderFrom(Set<int> ticked, AllergyOrderStatus status) {
  if (ticked.isEmpty) return (ids: const <int>[], problem: 'Tick the allergies to order.');
  final ids = [for (final id in ticked) if (status.needs(id)) id]..sort();
  if (ids.isEmpty) {
    return (ids: const <int>[], problem: 'The ticked allergies already have an order. Tick one that shows Needs Order.');
  }
  return (ids: ids, problem: null);
}
