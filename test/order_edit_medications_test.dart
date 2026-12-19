import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_medications_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

void main() {
  test('Edit Medications is found by its label, HTML or not', () {
    expect(isEditMedications('Edit Medications'), isTrue);
    expect(isEditMedications('<b> Edit medications </b>'), isTrue);
    expect(isEditMedications('Edit Frequencies'), isFalse);
  });

  test('from an order, a save never asks for another order', () {
    expect(
        savedMedicationMessage(
            discontinued: false, changed: false, existing: false),
        'Medication added. Create Order for it.');
    expect(
        savedMedicationMessage(
            discontinued: false, changed: true, existing: false, fromOrder: true),
        'Medication changed.');
    expect(
        savedMedicationMessage(
            discontinued: true, changed: false, existing: false, fromOrder: true),
        'Medication discontinued.');
    expect(
        savedMedicationMessage(
            discontinued: false, changed: false, existing: true),
        'Medication added.');
  });

  Future<void> pump(WidgetTester tester, {required bool fromOrder}) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onError?.call(d);
    };
    addTearDown(() => FlutterError.onError = onError);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => AddMedicationPopup(
                  ptId: 1, fromOrder: fromOrder, searchDrugs: (_) async => []),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('from an order: no Create Order, a note instead', (tester) async {
    await pump(tester, fromOrder: true);
    expect(find.text('Create Order'), findsNothing);
    expect(find.text(kFromOrderNote), findsOneWidget);
  });

  testWidgets('from Plan of Care: Create Order is there', (tester) async {
    await pump(tester, fromOrder: false);
    expect(find.text('Create Order'), findsOneWidget);
    expect(find.text(kFromOrderNote), findsNothing);
  });

  testWidgets('from an order: Cancel goes back to the order', (tester) async {
    await pump(tester, fromOrder: true);
    expect(find.byType(AddMedicationPopup), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AddMedicationPopup), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
