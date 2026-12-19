import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_allergies/poc_allergies_popup.dart';

PocAllergyData allergy(int id, String name) => PocAllergyData(
      allergyId: id,
      allergen: name,
      reaction: 'Rash',
      startDate: '',
      isNkfa: false,
      source: const PocSource(),
    );

void main() {
  testWidgets('Save adds the allergy on the left and keeps the popup open',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onError?.call(d);
    };
    addTearDown(() => FlutterError.onError = onError);

    final stored = [allergy(1, 'Penicillin')];
    final saved = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => PocAllergiesPopup(
                ptId: 1,
                loadAllergies: () async => List.of(stored),
                saveAllergy: (allergen, reaction, date) async {
                  saved.add(allergen);
                  stored.add(allergy(stored.length + 1, allergen));
                },
              ),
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
    expect(find.textContaining('Penicillin'), findsWidgets);

    final allergyField = find.byType(TextField).first;
    await tester.enterText(allergyField, 'Latex');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Save'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(saved, ['Latex']);
    expect(find.byType(PocAllergiesPopup), findsOneWidget,
        reason: 'Save must not close the popup');
    expect(find.textContaining('Latex'), findsWidgets,
        reason: 'the new allergy is listed on the left');
    expect(tester.widget<TextField>(allergyField).controller!.text, isEmpty,
        reason: 'the form is ready for the next allergy');

    await tester.tap(find.text('Cancel'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PocAllergiesPopup), findsNothing);
  });
}
