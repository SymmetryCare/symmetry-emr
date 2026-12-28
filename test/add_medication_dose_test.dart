import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';

DoseType type(String code) => doseTypeOf(code)!;

final drugs = [
  DrugOption(name: 'lisinopril 10 mg', rxcui: '1', doseTypes: [type('tablet')]),
  DrugOption(name: 'insulin glargine', rxcui: '2', doseTypes: [type('unit'), type('ml')]),
  const DrugOption(name: 'Multivitamin'),
];

PocMedicationData med({required String dose, List<DoseType> doseTypes = const []}) => PocMedicationData(
      id: 1, name: 'Lasix', dose: dose, frequency: 'Daily', route: '', indication: 'Edema',
      specialInstructions: '', startDate: '2026-11-02', pocStatus: 'existing', isHighRisk: false,
      isPrn: false, status: 'active', doseTypes: doseTypes);

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(WidgetTester tester, {List<PocMedicationData> current = const [], int? change}) async {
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
        body: AddMedicationPopup(
          ptId: 1,
          changeMedicationId: change,
          searchDrugs: (_) async => drugs,
          loadDoseTypes: () async => kDoseTypes,
          loadCurrent: () async => (PocMedicationList(current, ''), <dynamic>[]),
        ),
      ),
    ));
    await settle(tester);
  }

  Finder field(String text) => find.widgetWithText(TextField, text);
  Finder menuItem(String text) =>
      find.descendant(of: find.byType(PopupMenuItem<DoseType>), matching: find.text(text));

  Future<void> pick(WidgetTester tester, String name) async {
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await settle(tester);
    await tester.tap(find.text(name).last);
    await settle(tester);
  }

  testWidgets('the option is called Discontinue', (tester) async {
    await pump(tester);
    expect(find.text('Discontinue'), findsOneWidget);
    expect(find.text('Discontinued'), findsNothing);
  });

  testWidgets('one dose type is filled in and is the only choice', (tester) async {
    await pump(tester);
    expect(field('type'), findsOneWidget);
    await pick(tester, 'lisinopril 10 mg');
    expect(field('tablet'), findsOneWidget);
    await tester.tap(field('tablet'));
    await settle(tester);
    expect(find.byType(PopupMenuItem<DoseType>), findsOneWidget);
  });

  testWidgets('several dose types: only those are offered, none filled in', (tester) async {
    await pump(tester);
    await pick(tester, 'insulin glargine');
    expect(field('type'), findsOneWidget);
    await tester.tap(field('type'));
    await settle(tester);
    expect(find.byType(PopupMenuItem<DoseType>), findsNWidgets(2));
    await tester.tap(menuItem('units'));
    await settle(tester);
    expect(field('units'), findsOneWidget);
    // Another medication without that type: it goes.
    await pick(tester, 'lisinopril 10 mg');
    expect(field('units'), findsNothing);
    expect(field('tablet'), findsOneWidget);
  });

  testWidgets('a medication not in the list, or an edited name, offers every type', (tester) async {
    await pump(tester);
    await pick(tester, 'lisinopril 10 mg');
    await tester.enterText(field('lisinopril 10 mg'), 'My tea');
    await settle(tester);
    expect(field('type'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // closes the as-you-type list
    await settle(tester);
    await tester.tap(field('type'));
    await settle(tester);
    expect(menuItem('tablet'), findsOneWidget);
    expect(menuItem('puff'), findsOneWidget);
  });

  testWidgets('Change fills the amount and the type of the saved dose', (tester) async {
    await pump(tester, current: [med(dose: '2 Tablets', doseTypes: [type('tablet')])], change: 1);
    expect(field('2'), findsOneWidget);
    expect(field('tablet'), findsOneWidget);
  });

  testWidgets('a saved dose that is not one amount and one type stays as text', (tester) async {
    await pump(tester, current: [med(dose: '1 tab in the morning')], change: 1);
    expect(field('1 tab in the morning'), findsOneWidget);
    expect(field('type'), findsOneWidget);
  });
}
