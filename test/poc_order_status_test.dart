import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

/// Which Plan of Care changes need a Physician Order (every section but
/// Medications and Allergies), as docs/plan-of-care-orders-backend-spec.md.
void main() {
  final status = PocOrderStatus.fromJson({
    'needsOrder': [
      {'changeId': 91, 'section': 'safety-measures', 'itemKey': '412', 'text': 'Fall precautions', 'kind': 'new'},
      {'changeId': 92, 'section': 'dme-supplies', 'itemKey': '30', 'text': 'Walker', 'kind': 'removed'},
      {'changeId': 93, 'section': 'eligibility', 'itemKey': 'homebound', 'text': 'Homebound status', 'kind': 'changed'},
      {'changeId': 94, 'section': 'medications', 'itemKey': '1', 'text': 'Not ordered here'},
      {'section': 'prognosis', 'itemKey': '2', 'text': 'No id'},
      'rubbish',
    ],
    'ordered': [
      {'section': 'safety-measures', 'itemKey': 380, 'patientFormId': 5521, 'createdAt': '2026-12-21T12:00:00'},
      {'section': 'diagnosis', 'itemKey': '7', 'patientFormId': null, 'createdAt': '2026-12-01'},
    ],
  });

  test('reads the changes and skips what it cannot order', () {
    expect([for (final c in status.needsOrder) c.changeId], [91, 92, 93]);
    expect(status.needs('safety-measures', '412'), isTrue);
    // The same item number in another section is another item.
    expect(status.needs('dme-supplies', '412'), isFalse);
    expect(status.inSection('dme-supplies').single.removed, isTrue);
    expect([for (final c in status.needsOrder) c.kindLabel], ['New', 'Removed', 'Changed']);
  });

  test('an ordered item has its date; one from the plan of care has no order form', () {
    final order = status.orderOf('safety-measures', '380')!;
    expect(order.label, 'Order created 12/21/2026');
    expect(order.patientFormId, 5521);
    final original = status.orderOf('diagnosis', '7')!;
    expect(original.label, 'Order created 12/01/2026');
    expect(original.patientFormId, isNull);
  });

  test('an answer without them needs no orders', () {
    for (final data in [null, '', const <String, dynamic>{}, {'needsOrder': null, 'ordered': 3}]) {
      final s = PocOrderStatus.fromJson(data);
      expect(s.needsOrder, isEmpty);
      expect(s.ordered, isEmpty);
    }
  });

  test('the S-BAR gets one Plan of Care part, replaced when it changes', () {
    const first = '$kPlanOfCareNoteHeading\nSafety Measures: added Fall precautions';
    const second = '$first\nDME/Supplies: removed Walker';
    const allergy = 'New allergy: Latex\n\nNo drug interactions noted.';
    final once = withNotePart('The brief.\n\n$allergy', first, OrderNotePart.planOfCare);
    expect(once, 'The brief.\n\n$allergy\n\n$first');
    final typed = '$once\n\nTyped by the clinician.';
    expect(withNotePart(typed, second, OrderNotePart.planOfCare),
        'The brief.\n\n$allergy\n\n$second\n\nTyped by the clinician.');
  });

  test('after deleting an order, says it took back Plan of Care changes', () {
    expect(orderDeletedMessage({'diagnoses': 1, 'planOfCare': 2}),
        'Physician Order deleted, with what it added or changed: 1 diagnosis, 2 other Plan of Care changes.');
  });
}
