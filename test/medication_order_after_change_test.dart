import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

PocMedicationData med(int id, {String pocStatus = 'existing', String name = 'Baclofen'}) =>
    PocMedicationData(
      id: id,
      name: name,
      dose: '12 mg',
      frequency: 'Daily',
      route: 'PO',
      indication: 'x',
      specialInstructions: '',
      startDate: '2026-12-01',
      pocStatus: pocStatus,
      isHighRisk: false,
      isPrn: false,
      status: 'active',
    );

Map<String, dynamic> orderRow(int medId, String type) => {
      'type': type,
      'relatedId': medId,
      'patientFormId': 9,
      'createdAt': '2026-12-18T10:00:00Z',
    };

void main() {
  final orders = medicationOrdersFrom([
    orderRow(1, 'medication_add'),
    orderRow(2, 'medication_add'),
    orderRow(3, 'medication_change'),
  ]);

  test('an order made when the medication was added still counts if nothing changed', () {
    expect(currentlyOrdered([med(1)], orders), {1});
  });

  test('changed in this popup: the old order no longer counts (Save makes no order)', () {
    expect(currentlyOrdered([med(1)], orders, changedHere: {1}), isEmpty);
    expect(medicationNeedsOrder(med(1, pocStatus: 'changed'),
        currentlyOrdered([med(1, pocStatus: 'changed')], orders, changedHere: {1})), isTrue);
  });

  test('Create Order in this popup covers it again', () {
    expect(currentlyOrdered([med(1)], orders, changedHere: {1}, orderedHere: {1}), {1});
  });

  test('changed earlier with only an add order: needs a new order', () {
    expect(currentlyOrdered([med(2, pocStatus: 'changed')], orders), isEmpty);
    expect(currentlyOrdered([med(3, pocStatus: 'changed')], orders), {3});
  });

  test('never ordered: not ordered', () {
    expect(currentlyOrdered([med(4, pocStatus: 'new')], orders), isEmpty);
  });

  testWidgets('a changed medication with only its add order shows *Needs Order',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onError?.call(d);
    };
    addTearDown(() => FlutterError.onError = onError);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AddMedicationPopup(
          ptId: 1,
          searchDrugs: (_) async => [],
          loadCurrent: () async => (
            PocMedicationList([
              med(1, name: 'Aspirin'),
              med(2, pocStatus: 'changed', name: 'Baclofen'),
            ], ''),
            <dynamic>[orderRow(1, 'medication_add'), orderRow(2, 'medication_add')],
          ),
        ),
      ),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Aspirin: unchanged, its order still counts. Baclofen: changed since.
    expect(find.textContaining('Order created'), findsOneWidget);
    expect(find.text('*Needs Order'), findsOneWidget);
  });
}
