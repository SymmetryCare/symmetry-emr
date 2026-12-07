import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/emr_note_flip.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

bool _tinted(WidgetTester tester) =>
    tester.widgetList<ColoredBox>(find.byType(ColoredBox)).any((b) => b.color == kEmrNoteRowFill);

void main() {
  testWidgets('a row with a note is tinted and flips to it', (tester) async {
    var opened = 0;
    await tester.pumpWidget(_host(EmrNoteFlip(
      note: 'Gate code is 4412#.',
      scale: 1,
      minHeight: 60,
      onOpen: () => opened++,
      child: const SizedBox(height: 60, child: Text('Aaron Wang')),
    )));
    expect(_tinted(tester), isTrue);

    await tester.tap(find.text('Aaron Wang'));
    await tester.pumpAndSettle();
    expect(find.text('Gate code is 4412#.'), findsOneWidget);
    expect(opened, 0);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Aaron Wang'), findsOneWidget);
  });

  testWidgets('a row without a note opens the patient, not tinted', (tester) async {
    var opened = 0;
    await tester.pumpWidget(_host(EmrNoteFlip(
      note: '',
      scale: 1,
      minHeight: 60,
      onOpen: () => opened++,
      child: const SizedBox(height: 60, child: Text('Angela Edwards')),
    )));
    expect(_tinted(tester), isFalse);

    await tester.tap(find.text('Angela Edwards'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('No Note here'), findsNothing);
    expect(find.text('Angela Edwards'), findsOneWidget);
  });

  testWidgets('without onOpen (Needs Correction) it flips as before', (tester) async {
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
