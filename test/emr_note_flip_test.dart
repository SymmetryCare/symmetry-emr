import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/emr_note_flip.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

bool _tinted(WidgetTester tester) =>
    tester.widgetList<ColoredBox>(find.byType(ColoredBox)).any((b) => b.color == kEmrNoteRowFill);

/// A documentation row like the dashboard's: patient cell, blank middle,
/// and a "%" target on the right with its own tap.
Widget _row(
  String note, {
  required VoidCallback onPatient,
  required VoidCallback onForm,
}) =>
    EmrNoteFlip(
      note: note,
      scale: 1,
      minHeight: 60,
      noteRowsOnly: true,
      child: SizedBox(
        height: 60,
        child: Row(children: [
          EmrPatientLink(onTap: onPatient, child: const Text('Aaron Wang')),
          const Expanded(child: Center(child: Text('Skilled Nursing'))),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onForm,
            child: const Text('40%'),
          ),
        ]),
      ),
    );

void main() {
  testWidgets('row with a note: tinted, the rest of the row flips to it', (tester) async {
    var patient = 0, form = 0;
    await tester.pumpWidget(_host(_row('Gate code is 4412#.',
        onPatient: () => patient++, onForm: () => form++)));
    expect(_tinted(tester), isTrue);

    await tester.tap(find.text('Skilled Nursing'));
    await tester.pumpAndSettle();
    expect(find.text('Gate code is 4412#.'), findsOneWidget);
    expect((patient, form), (0, 0));

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Aaron Wang'), findsOneWidget);
  });

  testWidgets('patient cell opens the chart and % opens the form, with or without a note',
      (tester) async {
    for (final note in ['Gate code is 4412#.', '']) {
      var patient = 0, form = 0;
      await tester.pumpWidget(_host(_row(note,
          onPatient: () => patient++, onForm: () => form++)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Aaron Wang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('40%'));
      await tester.pumpAndSettle();

      expect((patient, form), (1, 1), reason: 'note: "$note"');
      expect(find.text('Note :'), findsNothing, reason: 'note: "$note"');
    }
  });

  testWidgets('row without a note: not tinted, the rest of the row does nothing', (tester) async {
    var patient = 0, form = 0;
    await tester.pumpWidget(_host(_row('', onPatient: () => patient++, onForm: () => form++)));
    expect(_tinted(tester), isFalse);

    await tester.tap(find.text('Skilled Nursing'));
    await tester.pumpAndSettle();
    expect(find.text('No Note here'), findsNothing);
    expect(find.text('Note :'), findsNothing);
    expect((patient, form), (0, 0));
  });

  testWidgets('without noteRowsOnly it always flips', (tester) async {
    await tester.pumpWidget(_host(const EmrNoteFlip(
      note: '',
      scale: 1,
      minHeight: 60,
      child: SizedBox(height: 60, child: Text('Row')),
    )));
    expect(_tinted(tester), isFalse);
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.text('No Note here'), findsOneWidget);
  });
}
