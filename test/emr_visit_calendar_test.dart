import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_visit_calendar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

ClinicianCalendarVisitData _visit(int id, String from, String to, {bool done = false}) => ClinicianCalendarVisitData(
      visitId: id,
      patientName: 'Patient $id',
      visitTypeName: 'SOC',
      discipline: 'RN',
      disciplineColor: '#6c5ce7',
      visiteDateTimeFrom: from,
      visitDateTimeTo: to,
      isVisitCompleted: done,
    );

void main() {
  testWidgets('groups visits of one slot and shows the day count', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = ClinicTime.today();
    String at(int h, int m) => ClinicTime.toWire(DateTime(today.year, today.month, today.day, h, m));
    final visits = [
      for (var i = 0; i < 6; i++) _visit(i, at(7, 0), at(8, 0)),
      _visit(10, at(13, 0), at(14, 0), done: true),
    ];
    int? opened;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmrVisitCalendar(
          visits: visits,
          view: 'Week',
          onView: (_) {},
          day: today,
          onDayChanged: (_) {},
          onOpenVisit: (id) => opened = id,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('6 visits · 7:00 AM'), findsOneWidget);
    expect(find.text('7 visits this week'), findsOneWidget);
    expect(find.text('RN'), findsWidgets);
    expect(opened, isNull);
  });

  testWidgets('clinician calendar can hide the discipline badge', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = ClinicTime.today();
    String at(int h, int m) => ClinicTime.toWire(DateTime(today.year, today.month, today.day, h, m));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmrVisitCalendar(
          visits: [_visit(1, at(9, 0), at(10, 0)), _visit(2, at(9, 0), at(10, 0))],
          view: 'Week',
          onView: (_) {},
          day: today,
          onDayChanged: (_) {},
          onOpenVisit: (_) {},
          showDiscipline: false,
          heightPerMinute: 2.0,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Patient 1'), findsOneWidget);
    expect(find.text('RN'), findsNothing);
    // Each grouped visit row carries the patient photo (initials here).
    expect(find.byType(EmrAvatar), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
