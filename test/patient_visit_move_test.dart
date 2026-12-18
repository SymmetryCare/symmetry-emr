import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_visit_calendar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_visit_move.dart';

ClinicianCalendarVisitData visit({
  int id = 1,
  String clinician = 'Ryan Mendoza',
  String from = '2026-12-11T09:00:00.000Z',
  String? to = '2026-12-11T10:00:00.000Z',
  bool completed = false,
  bool missed = false,
  bool onWay = false,
  bool? canMove,
}) =>
    ClinicianCalendarVisitData(
      visitId: id,
      patientName: clinician,
      visiteDateTimeFrom: from,
      visitDateTimeTo: to,
      isVisitCompleted: completed,
      isVisitMissed: missed,
      onWay: onWay,
      canMove: canMove,
    );

void main() {
  final now = DateTime(2026, 12, 3, 8);

  group('canMoveVisit', () {
    test('a visit still to be done moves', () {
      expect(canMoveVisit(visit()), isTrue);
    });
    test('completed, missed and in-progress visits stay', () {
      expect(canMoveVisit(visit(completed: true)), isFalse);
      expect(canMoveVisit(visit(missed: true)), isFalse);
      expect(canMoveVisit(visit(onWay: true)), isFalse);
    });
    test('a visit without an id or start stays', () {
      expect(canMoveVisit(visit(id: 0)), isFalse);
      expect(canMoveVisit(visit(from: '')), isFalse);
    });
    test("another discipline's visit stays (the server says canMove false)", () {
      expect(canMoveVisit(visit(canMove: false)), isFalse);
      expect(canMoveVisit(visit(canMove: true)), isTrue);
    });
  });

  test('visitLength keeps the length; an hour when the end is missing', () {
    expect(visitLength(visit()), const Duration(hours: 1));
    expect(
        visitLength(visit(to: '2026-12-11T09:45:00.000Z')),
        const Duration(minutes: 45));
    expect(visitLength(visit(to: null)), const Duration(hours: 1));
    expect(visitLength(visit(to: '2026-12-11T09:05:00.000Z')),
        const Duration(minutes: 15));
  });

  test('sameTimeOn moves the day and keeps the time of day', () {
    expect(sameTimeOn(visit(), DateTime(2026, 12, 5)),
        DateTime(2026, 12, 5, 9));
  });

  group('moveProblem', () {
    final v = visit();
    String? problem(DateTime start, {DateTime? end, List<ClinicianCalendarVisitData> others = const []}) =>
        moveProblem(
          visit: v,
          start: start,
          end: end ?? start.add(const Duration(hours: 1)),
          others: [v, ...others],
          now: now,
        );

    test('a free day before the due date is fine', () {
      expect(problem(DateTime(2026, 12, 5, 9)), isNull);
    });
    test('the end must be after the start', () {
      expect(problem(DateTime(2026, 12, 5, 9), end: DateTime(2026, 12, 5, 8)),
          contains('end time'));
    });
    test('nothing changed', () {
      expect(problem(DateTime(2026, 12, 11, 9)), contains('new date'));
    });
    test('not into the past', () {
      expect(problem(DateTime(2026, 12, 2, 9)), contains('later than now'));
    });
    test('the same clinician sees the patient once a day', () {
      final other = visit(id: 2, from: '2026-12-05T14:00:00.000Z',
          to: '2026-12-05T15:00:00.000Z');
      expect(problem(DateTime(2026, 12, 5, 9), others: [other]),
          contains('Ryan Mendoza already has a visit'));
    });
    test('another clinician, or a missed visit, that day is fine', () {
      final pta = visit(id: 2, clinician: 'Jackie Ross',
          from: '2026-12-05T14:00:00.000Z');
      final missed = visit(id: 3, from: '2026-12-05T14:00:00.000Z',
          missed: true);
      expect(problem(DateTime(2026, 12, 5, 9), others: [pta, missed]), isNull);
    });
  });

  test('onOrBeforeDue compares days, not times', () {
    final due = DateTime(2026, 12, 6);
    expect(onOrBeforeDue(DateTime(2026, 12, 6, 17), due), isTrue);
    expect(onOrBeforeDue(DateTime(2026, 12, 5, 9), due), isTrue);
    expect(onOrBeforeDue(DateTime(2026, 12, 7, 8), due), isFalse);
  });

  test('dropMinute snaps to 15 minutes and stays inside the day', () {
    // 2 px a minute: 600 px = 5:00 AM, 615 px ~ 5:07 -> 5:00, 620 -> 5:15.
    expect(dropMinute(600, 2), 300);
    expect(dropMinute(614, 2), 300);
    expect(dropMinute(620, 2), 315);
    expect(dropMinute(-40, 2), 0);
    // A one-hour visit can start at 11 PM at the latest.
    expect(dropMinute(5000, 2, length: 60), 23 * 60);
  });
}
