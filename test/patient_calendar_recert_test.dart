import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_calendar_popup.dart';

/// The test font is wider than the app's: overflow is layout noise here.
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
  final due = DateTime(today.year, today.month + 1, 14);
  final window = (from: DateTime(due.year, due.month, 10), to: due);
  final booked = DateTime(due.year, due.month, 20, 9);

  late DateTime visitAt;
  late List<DateTime> saved;

  ClinicianCalendarVisitData visit(int id, DateTime at,
          {String name = 'Ryan Mendoza', String discipline = 'RN'}) =>
      ClinicianCalendarVisitData(
        visitId: id,
        patientName: name,
        discipline: discipline,
        visitTypeName: 'Skilled Nursing',
        visiteDateTimeFrom: ClinicTime.toWire(at),
        visitDateTimeTo: ClinicTime.toWire(at.add(const Duration(hours: 1))),
        isVisitCompleted: false,
        isVisitMissed: false,
      );

  /// Opens the calendar from a button, as the dashboard does, so the
  /// calendar's own result (true: closed for Recert) can be read.
  Future<List<Object?>> open(
    WidgetTester tester, {
    RecertMoveTarget? recert,
    List<ClinicianCalendarVisitData> others = const [],
  }) async {
    ignoreOverflow();
    tester.view.physicalSize = const Size(1500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <Object?>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(await showDialog<bool>(
              context: context,
              builder: (_) => PatientCalendarPopup(
                patientId: 1,
                patientName: 'Dennis Hernandez',
                dueDate: window.to,
                dueLabel: 'Recert Window Ends',
                recert: recert,
                loadVisits: (_, __, ___) async =>
                    [visit(7, visitAt), ...others],
                moveVisit: (_, v, start, end, reasonId) async {
                  saved.add(start);
                  visitAt = start;
                  return null;
                },
                loadReasons: (_) async => const [],
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  Future<void> drag(WidgetTester tester, Finder from, Finder to) async {
    final gesture = await tester.startGesture(tester.getCenter(from));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(to));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  setUp(() {
    visitAt = booked;
    saved = [];
  });

  final card = find.text('Ryan · 9:00 AM');

  testWidgets('the days of the months before and after show their visits',
      (tester) async {
    // A day on this month's grid that belongs to the next month (or, when
    // the month ends on a Saturday, to the month before).
    final last = DateTime(due.year, due.month + 1, 0);
    final other = last.weekday % 7 != 6
        ? DateTime(last.year, last.month, last.day + 1, 11)
        : DateTime(due.year, due.month, 0, 11);
    await open(tester, others: [
      visit(8, other, name: 'Maria Chen', discipline: 'OT'),
    ]);
    expect(find.text('Maria · 11:00 AM'), findsOneWidget);
  });

  testWidgets('recert mode: the note says how, the window is highlighted',
      (tester) async {
    await open(
      tester,
      recert: RecertMoveTarget(
        window: window,
        discipline: 'RN',
        suggested: visit(7, booked),
      ),
    );
    expect(find.text('Move a visit into the recert window to mark Recert'),
        findsOneWidget);
    expect(find.textContaining('Drag one of your RN visits onto a highlighted'),
        findsOneWidget);
    expect(find.textContaining('Closest one to move: your RN visit'),
        findsOneWidget);
    expect(find.text('Recert Window'), findsOneWidget);
    expect(find.text('Recert window'), findsOneWidget); // legend
    // The window replaces the single due day.
    expect(find.text('Due'), findsNothing);
  });

  testWidgets('a move into the window asks, then closes the calendar',
      (tester) async {
    final results = await open(
      tester,
      recert: RecertMoveTarget(window: window, discipline: 'RN'),
    );
    await drag(tester, card, find.text('12'));
    expect(find.text('Move Visit for Recert'), findsOneWidget);
    expect(find.text('Move this visit and mark Recert?'), findsOneWidget);
    expect(find.textContaining('This visit becomes the recert visit'),
        findsOneWidget);
    await tester.tap(find.text('Yes, Mark As Recert'));
    await tester.pumpAndSettle();

    expect(saved, [DateTime(due.year, due.month, 12, 9)]);
    expect(find.text('Patient Calendar'), findsNothing);
    expect(results, [true]);
  });

  testWidgets('a move outside the window keeps the calendar open',
      (tester) async {
    final results = await open(
      tester,
      recert: RecertMoveTarget(window: window, discipline: 'RN'),
    );
    await drag(tester, card, find.text('8'));
    expect(find.text('Reschedule Visit'), findsOneWidget);
    expect(find.textContaining('Not in the recert window'), findsOneWidget);
    await tester.tap(find.text('Yes, Move'));
    await tester.pumpAndSettle();

    expect(saved, [DateTime(due.year, due.month, 8, 9)]);
    expect(find.text('Patient Calendar'), findsOneWidget);
    expect(results, isEmpty);
  });

  test('RecertMoveTarget: only the discipline\'s visits in the window', () {
    final target = RecertMoveTarget(window: window, discipline: 'RN');
    final inside = DateTime(due.year, due.month, 11, 9);
    expect(target.converts(visit(1, booked), inside), isTrue);
    expect(target.converts(visit(1, booked), booked), isFalse);
    expect(
        target.converts(visit(1, booked, discipline: 'PT'), inside), isFalse);
    expect(target.contains(window.from), isTrue);
    expect(target.contains(DateTime(due.year, due.month, 14, 23)), isTrue);
  });
}
