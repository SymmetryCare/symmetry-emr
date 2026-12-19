import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';

PocMedicationData med(int id) => PocMedicationData(
      id: id,
      name: 'Medication $id',
      dose: '10 mg',
      frequency: 'Daily',
      route: 'PO',
      indication: 'Test',
      specialInstructions: '',
      startDate: '2026-11-02',
      pocStatus: 'existing',
      isHighRisk: false,
      isPrn: false,
      status: 'active',
    );

void main() {
  testWidgets('a long Current Medications list scrolls; Create Order stays on screen',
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
          loadCurrent: () async =>
              (PocMedicationList([for (var i = 1; i <= 30; i++) med(i)], ''), <dynamic>[]),
        ),
      ),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final screen = tester.getRect(find.byType(Dialog));
    final button = tester.getRect(find.text('Create Order'));
    expect(screen.contains(button.center), isTrue,
        reason: 'Create Order must stay inside the popup');
    expect(find.byType(EmrScrollbar), findsOneWidget);
    // The last medication is below the fold until the list is scrolled.
    final last = find.text('Medication 30 10 mg');
    expect(tester.getRect(last).top, greaterThan(button.top));
    await tester.drag(find.text('Medication 1 10 mg'), const Offset(0, -2000));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(last).bottom, lessThan(button.top));
    // The button did not move.
    expect(tester.getRect(find.text('Create Order')), button);
  });
}
