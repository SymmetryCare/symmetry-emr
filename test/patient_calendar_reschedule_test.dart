import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_calendar_popup.dart';

/// The test font is wider than the app's, so the month label in the
/// date navigator overflows; that is layout noise, not what is tested here.
void ignoreOverflow() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

void main() {
  final today = ClinicTime.today();
  // Next month, so every day used is in the future and on one month grid.
  final due = DateTime(today.year, today.month + 1, 10);
  final booked = DateTime(due.year, due.month, 20, 9);
  final day = DateFormat('EEE, MM/dd/yyyy');

  late DateTime visitAt;
  late int loads;
  late List<(DateTime, DateTime)> saved;
  late int movedCalls;

  ClinicianCalendarVisitData visit() => ClinicianCalendarVisitData(
        visitId: 7,
        patientName: 'Ryan Mendoza',
        discipline: 'RN',
        visitTypeName: 'Reassessment',
        visiteDateTimeFrom: ClinicTime.toWire(visitAt),
        visitDateTimeTo: ClinicTime.toWire(visitAt.add(const Duration(hours: 1))),
        isVisitCompleted: false,
        isVisitMissed: false,
      );

  Future<void> open(WidgetTester tester) async {
    ignoreOverflow();
    tester.view.physicalSize = const Size(1500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PatientCalendarPopup(
          patientId: 1,
          patientName: 'Dennis Hernandez',
          dueDate: due,
          dueLabel: 'Reassessment Due',
          loadVisits: (_, __, ___) async {
            loads++;
            return [visit()];
          },
          moveVisit: (_, v, start, end, reasonId) async {
            saved.add((start, end));
            visitAt = start;
            return null;
          },
          onVisitMoved: () => movedCalls++,
          loadReasons: (_) async => const [],
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() {
    visitAt = booked;
    loads = 0;
    saved = [];
    movedCalls = 0;
  });

  final card = find.text('Ryan · 9:00 AM');

  testWidgets('clicking a visit opens Reschedule with its own time',
      (tester) async {
    await open(tester);
    expect(card, findsOneWidget);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Reschedule Visit'), findsOneWidget);
    expect(find.text(day.format(booked)), findsOneWidget);
    // Nothing changed yet: Save waits for a new date or time.
    expect(find.text('Pick a new date or time.'), findsOneWidget);
    expect(find.text('Move this visit?'), findsNothing);
    expect(find.text('Save'), findsOneWidget);
    // Booked after the due date: the dialog says so.
    expect(find.textContaining('After the reassessment due date'),
        findsOneWidget);
  });

  testWidgets('dragging a visit to an earlier day saves it there',
      (tester) async {
    await open(tester);
    final target = find.text('8');
    expect(target, findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(card));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(target));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final newStart = DateTime(due.year, due.month, 8, 9);
    expect(find.text('Reschedule Visit'), findsOneWidget);
    expect(find.text('Move this visit?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text(day.format(newStart)), findsOneWidget);
    expect(find.textContaining('On or before the reassessment due date'),
        findsOneWidget);

    final loadsBefore = loads;
    await tester.tap(find.text('Yes, Move'));
    await tester.pumpAndSettle();

    expect(saved, [(newStart, newStart.add(const Duration(hours: 1)))]);
    expect(movedCalls, 1);
    expect(loads, greaterThan(loadsBefore));
    expect(find.text('Reschedule Visit'), findsNothing);
    expect(find.text('Visit rescheduled.'), findsOneWidget);
  });

  testWidgets('Day view: dragging a visit down moves it later that day',
      (tester) async {
    await open(tester);
    // Pick the visit's day in Month, then switch to Day.
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();

    final tile = find.text('Ryan Mendoza').first;
    final gesture = await tester.startGesture(tester.getCenter(tile));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    // 1.6 px a minute: about two hours down.
    await gesture.moveBy(const Offset(0, 172));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Move this visit?'), findsOneWidget);
    await tester.tap(find.text('Yes, Move'));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    final (start, end) = saved.single;
    expect(DateUtils.isSameDay(start, booked), isTrue);
    expect(start.isAfter(booked), isTrue);
    expect(start.minute % 15, 0);
    expect(end.difference(start), const Duration(hours: 1));
  });

  testWidgets('Cancel after a drop keeps the visit where it was',
      (tester) async {
    await open(tester);
    final gesture = await tester.startGesture(tester.getCenter(card));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text('8')));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Move this visit?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Move this visit?'), findsNothing);
    expect(saved, isEmpty);
    expect(movedCalls, 0);
    expect(card, findsOneWidget);
  });

  testWidgets('a completed visit is not offered for a move', (tester) async {
    ignoreOverflow();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PatientCalendarPopup(
          patientId: 1,
          patientName: 'Dennis Hernandez',
          dueDate: due,
          loadVisits: (_, __, ___) async => [
            ClinicianCalendarVisitData(
              visitId: 7,
              patientName: 'Ryan Mendoza',
              visiteDateTimeFrom: ClinicTime.toWire(booked),
              visitDateTimeTo:
                  ClinicTime.toWire(booked.add(const Duration(hours: 1))),
              isVisitCompleted: true,
            ),
          ],
          moveVisit: (_, __, ___, ____, _____) async => null,
          loadReasons: (_) async => const [],
        ),
      ),
    ));
    tester.view.physicalSize = const Size(1500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Reschedule Visit'), findsNothing);
    expect(find.text("A completed visit can't be rescheduled."),
        findsOneWidget);
  });
}
