import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_visit_calendar.dart';
// TODO(calendar): needed again (EmrAvatar) when the grouped slot card is back.
// import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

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

    // Single-visit cards fill in a few frames after they appear (_Deferred).
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // TODO(calendar): temporary - only the first visit of a slot is shown.
    // Restore when the grouped slot card is back:
    // expect(find.textContaining('6 visits · 7:00 AM'), findsOneWidget);
    expect(find.textContaining('6 visits · 7:00 AM'), findsNothing);
    expect(find.text('Patient 0'), findsWidgets);
    expect(find.text('Patient 1'), findsNothing);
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

    // Single-visit cards fill in a few frames after they appear (_Deferred).
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // TODO(calendar): temporary - only the first visit of a slot is shown.
    // Restore when the grouped slot card is back:
    // expect(find.text('Patient 1'), findsOneWidget);
    // // Each grouped visit row carries the patient photo (initials here).
    // expect(find.byType(EmrAvatar), findsNWidgets(2));
    expect(find.text('Patient 1'), findsWidgets);
    expect(find.text('Patient 2'), findsNothing);
    expect(find.text('RN'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // TODO(calendar): temporary - remove with the one-visit-per-slot change.
  testWidgets('a shared slot shows only its first visit, sized to that visit', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = ClinicTime.today();
    String at(int h, int m) => ClinicTime.toWire(DateTime(today.year, today.month, today.day, h, m));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmrVisitCalendar(
          // Same start; the second runs an hour longer.
          visits: [_visit(1, at(9, 0), at(10, 0)), _visit(2, at(9, 0), at(11, 0))],
          view: 'Week',
          onView: (_) {},
          day: today,
          onDayChanged: (_) {},
          onOpenVisit: (_) {},
          heightPerMinute: 2.0,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.text('Patient 1'), findsOneWidget);
    expect(find.text('Patient 2'), findsNothing);
    // 60 min x 2 px, not the slot's 120 min.
    final card = find.ancestor(of: find.text('Patient 1'), matching: find.byType(SizedBox)).first;
    expect(tester.getSize(card).height, closeTo(120, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a visit that may move gets a pencil for an exact time; a done one none', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = ClinicTime.today();
    String at(int h, int m) => ClinicTime.toWire(DateTime(today.year, today.month, today.day, h, m));
    final edited = <int>[];
    final opened = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EmrVisitCalendar(
          visits: [_visit(1, at(9, 0), at(10, 0)), _visit(2, at(13, 0), at(14, 0), done: true)],
          view: 'Week',
          onView: (_) {},
          day: today,
          onDayChanged: (_) {},
          onOpenVisit: opened.add,
          heightPerMinute: 2.0,
          onMoveVisit: (_, __) {},
          canMove: (v) => v.isVisitCompleted != true,
          onEditVisit: (v) => edited.add(v.visitId!),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byType(Draggable<EmrCalVisit>), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined), warnIfMissed: true);
    await tester.pump(const Duration(milliseconds: 500));
    expect(edited, [1]);
    // The pencil only: the card under it does not open the visit.
    expect(opened, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
