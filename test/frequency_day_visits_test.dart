import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_day_visits.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

void main() {
  PatientDayVisit visit(int hour, String code, String type, String who,
          {String status = ''}) =>
      PatientDayVisit(
        DateTime(2027, 1, 12),
        code == 'PTA' ? 'PT' : code,
        code: code,
        label: scheduleVisitLabel(code, type, status),
        clinician: who,
        start: DateTime(2027, 1, 12, hour),
        completed: status == 'completed',
        missed: status == 'missed',
      );

  test('visitsByDay: each day, earliest first', () {
    final late = visit(15, 'OT', 'Occupational Therapy Visit', 'Maria Chen');
    final early = visit(9, 'PTA', 'Start of Care', 'Jackie Lopez');
    final byDay = visitsByDay([late, early]);
    expect(byDay.keys, [DateTime(2027, 1, 12)]);
    expect(byDay.values.single, [early, late]);
  });

  test('labels as on the Schedule tab', () {
    expect(visit(9, 'PTA', 'Start of Care', 'J').label, 'PTA SOC');
    expect(visit(9, 'OT', 'Occupational Therapy Visit', 'M').label,
        'OT Revisit');
    expect(visit(9, 'RN', 'Skilled Nursing', 'R', status: 'missed').label,
        'RN Missed Visit');
  });

  Future<void> pump(WidgetTester tester, List<PatientDayVisit> visits,
      {double height = 60}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 160,
            height: height,
            child: FrequencyDayVisitLines(visits),
          ),
        ),
      ),
    ));
  }

  testWidgets('shows the label and the clinician, a tick when completed',
      (tester) async {
    await pump(tester, [
      visit(9, 'PTA', 'Start of Care', 'Jackie Lopez', status: 'completed'),
      visit(13, 'OT', 'Occupational Therapy Visit', 'Maria Chen'),
    ]);
    expect(find.textContaining('PTA SOC', findRichText: true), findsOneWidget);
    expect(find.textContaining('Jackie Lopez', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('OT Revisit · Maria Chen', findRichText: true),
        findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('more visits than fit: the last line ends with "+N"',
      (tester) async {
    await pump(tester, [
      for (var h = 8; h < 13; h++)
        visit(h, 'RN', 'Skilled Nursing', 'Ryan Mendoza'),
    ], height: 46);
    // 46 px holds 3 lines: 3 visits, then "+2" for the other 2.
    expect(find.textContaining('RN Revisit', findRichText: true),
        findsNWidgets(3));
    expect(find.text('+2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hovering a day shows every visit in full', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: FrequencyDayVisitsHover(
            day: DateTime(2027, 1, 12),
            visits: [
              visit(9, 'PTA', 'Start of Care', 'Jackie Lopez',
                  status: 'completed'),
              visit(13, 'OT', 'Occupational Therapy Visit', 'Maria Chen'),
              visit(15, 'RN', 'Skilled Nursing', 'Ryan Mendoza',
                  status: 'missed'),
            ],
            child: const SizedBox(width: 160, height: 80, child: Text('12')),
          ),
        ),
      ),
    ));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('12')));
    await tester.pump(const Duration(seconds: 1));
    final card = tester.widget<Tooltip>(find.byType(Tooltip));
    final text = card.richMessage!.toPlainText();
    expect(text, contains('Tue, 01/12/2027 · 3 visits'));
    expect(text, contains('PTA SOC  ·  Jackie Lopez  ·  9:00 AM  ·  Completed'));
    expect(text, contains('OT Revisit  ·  Maria Chen  ·  1:00 PM  ·  Scheduled'));
    expect(text, contains('RN Missed Visit  ·  Ryan Mendoza  ·  3:00 PM  ·  Missed'));
    expect(find.textContaining('Maria Chen', findRichText: true), findsWidgets);
  });
}
