import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/allergy_order_status.dart';

void main() {
  final status = AllergyOrderStatus.fromJson({
    'needsOrder': [
      {'allergyId': 1, 'allergen': 'Penicillin', 'reaction': 'Rash', 'kind': 'new', 'ended': false},
      {'allergyId': 2, 'allergen': 'Latex', 'reaction': null, 'kind': 'removed', 'ended': true},
    ],
    'ordered': [
      {'allergyId': 3, 'patientFormId': 600, 'createdAt': '2026-12-21T18:00:00.000Z', 'type': 'allergy_add'},
    ],
  });

  test('reads which allergies need an order and the latest order of the rest', () {
    expect(status.needs(1), isTrue);
    expect(status.needs(3), isFalse);
    expect(status.removedNeedingOrder.map((n) => n.allergen), ['Latex']);
    expect(status.ordered[3]!.patientFormId, 600);
    expect(status.ordered[3]!.label, startsWith('Order created 12/2'));
    expect(AllergyOrderStatus.fromJson(null).needsOrder, isEmpty);
    // Ordered (3) is removed by ending it; new, never ordered (1) is deleted.
    expect(status.hasOrder(3), isTrue);
    expect(status.hasOrder(1), isFalse);
  });

  test('Create Order takes the ticked allergies that need one', () {
    expect(allergiesToOrderFrom({}, status).problem, 'Tick the allergies to order.');
    expect(allergiesToOrderFrom({3}, status).problem, contains('already have an order'));
    final pick = allergiesToOrderFrom({3, 2, 1}, status);
    expect(pick.problem, isNull);
    expect(pick.ids, [1, 2]);
  });
}
