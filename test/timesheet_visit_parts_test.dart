import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/timesheet_visit_parts.dart';

void main() {
  test('visit types show one word, not an acronym', () {
    // Same code as the Today's Visits strip.
    for (final name in [
      'Skilled Nursing Visit Note',
      'OASIS RN Recert',
      'Speech Therapy Reassessment',
      'OASIS RN Start Of Care',
      'Supervisory Notes',
      'Something Else Entirely',
    ]) {
      expect(timesheetVisitWord(name), todayVisitStripCode(name));
    }
    expect(timesheetVisitWord('OASIS RN Recert'), 'RECERT');
    expect(timesheetVisitWord('Speech Therapy Reassessment'), 'RECERT');
    expect(timesheetVisitWord('Supervisory Notes'), 'PRN');
  });

  testWidgets('the strip shows the word in the visit type colour',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: TimesheetVisitTypeStrip(typeOfVisit: 'Skilled Nursing Visit Note'),
      ),
    ));
    expect(find.text('PRN'), findsOneWidget);
    expect(find.text('SNVN'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a row shows its status and whether it is paid', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          TimesheetStatusChips(status: 'Completed', paid: true),
          TimesheetStatusChips(status: 'Pending', paid: false),
        ]),
      ),
    ));
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
  });

  testWidgets('the list reaches every row, with a scrollbar', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TimesheetVisitListView(
          itemCount: 8,
          itemBuilder: (_, i) => SizedBox(height: 70, child: Text('Row ${i + 1}')),
        ),
      ),
    ));
    expect(find.byType(Scrollbar), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Row 8'), 100,
        scrollable: find.byType(Scrollable));
    expect(find.text('Row 8'), findsOneWidget);
  });
}
