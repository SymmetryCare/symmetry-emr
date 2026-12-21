import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/route_schedule.dart';

final _day = DateTime(2026, 12, 21);
DateTime _t(int h, [int m = 0]) => DateTime(2026, 12, 21, h, m);

// Office at (0, 0); patients east along the equator, 0.1 degree (~11 km) apart.
ScheduleStop _stop(int id, double lng, int h, {bool fixed = false, int minutes = 45}) => ScheduleStop(
      id: id,
      lat: 0,
      lng: lng,
      start: _t(h),
      end: _t(h).add(Duration(minutes: minutes)),
      fixed: fixed,
    );

String _times(RouteSchedule s) => s.visits
    .map((v) => '${v.id}@${v.start.hour}:${v.start.minute.toString().padLeft(2, '0')}')
    .join(' ');

void main() {
  final early = DateTime(2026, 12, 20, 18);

  test('nearest first, from the start of the working day, after each drive', () {
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [_stop(3, .3, 8), _stop(1, .1, 9), _stop(2, .2, 10)],
      day: _day,
      workStart: 8 * 60,
      workEnd: 17 * 60,
      now: early,
    );
    expect(s.visits.map((v) => v.id), [1, 2, 3]);
    // ~11 km x 1.3 at 40 km/h = 22 min -> 25.
    expect(_times(s), '1@8:25 2@9:35 3@10:45');
    expect(s.changes.length, 3);
    expect(s.afterHours, 0);
  });

  test('starts at the clinician\'s own hour (10 AM)', () {
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [_stop(1, .1, 8)],
      day: _day,
      workStart: 10 * 60,
      workEnd: 18 * 60,
      now: early,
    );
    expect(_times(s), '1@10:25');
  });

  test('a locked visit keeps its time; the others fit around it', () {
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [
        _stop(1, .1, 13),
        _stop(9, .1, 9, fixed: true), // only at 9 AM
        _stop(2, .2, 14),
        _stop(3, .3, 15),
      ],
      day: _day,
      workStart: 8 * 60,
      workEnd: 17 * 60,
      now: early,
    );
    final locked = s.visits.firstWhere((v) => v.id == 9);
    expect(locked.start, _t(9));
    expect(locked.changed, isFalse);
    expect(s.changes.map((v) => v.id), isNot(contains(9)));
    // Nothing overlaps the locked 9:00-9:45, drives included.
    for (final v in s.visits.where((v) => v.id != 9)) {
      expect(v.end.isAfter(_t(9)) && v.start.isBefore(_t(9, 45)), isFalse, reason: '${v.id}');
    }
    // Drive order: in time order.
    for (var i = 1; i < s.visits.length; i++) {
      expect(s.visits[i].start.isAfter(s.visits[i - 1].start), isTrue);
    }
  });

  test('today: nothing before now; a visit under way is kept and the day goes on after it', () {
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [_stop(5, .1, 10, fixed: true), _stop(6, .2, 8)],
      day: _day,
      workStart: 8 * 60,
      workEnd: 17 * 60,
      now: _t(10, 7),
    );
    expect(s.visits.first.id, 5);
    expect(s.visits.last.start, _t(11, 10)); // 10:45 + 25 min drive
  });

  test('after a visit that keeps its time, the next stop is the one near it, not near home', () {
    // 8:30 visit far east (nothing fits before it); one patient near home
    // (west), one next to the 8:30 patient.
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [
        _stop(9, 1.0, 8, fixed: true, minutes: 45),
        _stop(1, -.3, 13),
        _stop(2, 1.1, 14),
      ],
      day: _day,
      workStart: 8 * 60,
      workEnd: 17 * 60,
      now: early,
    );
    expect(s.visits.map((v) => v.id), [9, 2, 1]);
  });

  test('marks visits that end after the working day', () {
    final s = scheduleRoute(
      fromLat: 0,
      fromLng: 0,
      stops: [_stop(1, .1, 9, minutes: 240), _stop(2, .2, 9, minutes: 240)],
      day: _day,
      workStart: 8 * 60,
      workEnd: 13 * 60,
      now: early,
    );
    expect(s.afterHours, 1);
    expect(s.visits.last.afterHours, isTrue);
  });

  test('drive minutes round up to 5, none for the same place', () {
    expect(driveMinutes(0, 0, 0, 0), 0);
    expect(driveMinutes(0, 0, 0, .01), 5);
    expect(driveMinutes(0, 0, 0, .1), 25);
  });
}
