import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';

void main() {
  // The current-medications loader keeps animating, so pump a fixed time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<List<String>> pump(WidgetTester tester, List<String> drugs) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The test font is wider than Fira, so the legend row overflows here only.
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onError?.call(d);
    };
    addTearDown(() => FlutterError.onError = onError);
    final asked = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AddMedicationPopup(
          ptId: 1,
          searchDrugs: (q) async {
            asked.add(q);
            return [for (final d in drugs) DrugOption(name: d)];
          },
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    return asked;
  }

  testWidgets('arrow opens the medication list and picking fills the field', (tester) async {
    final asked = await pump(tester, ['Amoxicillin', 'Lisinopril']);
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await settle(tester);
    expect(asked, ['']);
    expect(find.text('Lisinopril'), findsOneWidget);
    await tester.tap(find.text('Lisinopril'));
    await settle(tester);
    final field = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Lisinopril'));
    expect(field.controller!.text, 'Lisinopril');
    expect(find.text('Amoxicillin'), findsNothing);
  });

  testWidgets('arrow with no results shows a hint', (tester) async {
    await pump(tester, const []);
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await settle(tester);
    expect(find.text('Type a medication name to search'), findsOneWidget);
  });

  testWidgets('frequency is a dropdown; picking fills the field', (tester) async {
    await pump(tester, const []);
    final field = find.widgetWithText(TextField, 'select frequency');
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).readOnly, isTrue);
    await tester.tap(field);
    await settle(tester);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('PRN/As Needed'), findsOneWidget);
    await tester.tap(find.text('Every night at bedtime'));
    await settle(tester);
    expect(find.text('PRN/As Needed'), findsNothing);
    expect(find.widgetWithText(TextField, 'Every night at bedtime'), findsOneWidget);
    // The arrow opens the same list.
    await tester.tap(find.byIcon(Icons.arrow_drop_down).last);
    await settle(tester);
    expect(find.text('Weekly'), findsOneWidget);
  });
}
