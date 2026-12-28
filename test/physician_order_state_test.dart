import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';

void main() {
  test('reads which orders can be deleted and where each order is', () {
    final a = PhysicianOrdersAccess.fromJson({
      'patientFormIds': [12],
      'states': {'12': 'not_sent', '11': 'sent_for_signature', '10': 'signed', '9': 'odd'},
    });
    expect(a.deletable, {12});
    expect(a.states, {
      12: PhysicianOrderState.notSent,
      11: PhysicianOrderState.sentForSignature,
      10: PhysicianOrderState.signed,
    });
  });

  test('an older backend without states still gives the deletable orders', () {
    final a = PhysicianOrdersAccess.fromJson({'patientFormIds': [5]});
    expect(a.deletable, {5});
    expect(a.states, isEmpty);
    expect(PhysicianOrdersAccess.fromJson(null).deletable, isEmpty);
  });

  test('an order sent for signature does not look like one still to send', () {
    expect(physicianOrderBadge(PhysicianOrderState.sentForSignature)?.label, 'Sent for signature');
    expect(physicianOrderBadge(PhysicianOrderState.signed)?.label, 'Signed');
    expect(physicianOrderBadge(PhysicianOrderState.rejected)?.label, 'Rejected');
    expect(physicianOrderBadge(PhysicianOrderState.notSent), isNull);
    expect(physicianOrderBadge(null), isNull);
    expect(pendingOrderTooltip(PhysicianOrderState.notSent), 'Not sent for signature yet.');
    expect(pendingOrderTooltip(PhysicianOrderState.submitted), contains('can be deleted until QA approves it'));
    expect(pendingOrderTooltip(null), isNull);
  });

  test('an order not completed is a Draft (Submitted once submitted), never Pending', () {
    expect(unfinishedOrderBadge(null).label, 'Draft');
    expect(unfinishedOrderBadge(PhysicianOrderState.notSent).label, 'Draft');
    expect(unfinishedOrderBadge(PhysicianOrderState.submitted).label, 'Submitted');
  });
}
