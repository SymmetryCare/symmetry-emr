import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

void main() {
  test('visits get short names, as in the design', () {
    expect(scheduleVisitLabel('OT', 'Occupational Therapy Visit Note', 'pending'), 'OT Revisit');
    expect(scheduleVisitLabel('PT', 'SOC', 'completed'), 'PT SOC');
    expect(scheduleVisitLabel('OT', 'Occupational Therapy Evaluation', 'completed'), 'OT Eval');
    expect(scheduleVisitLabel('PTA', 'Physical Therapy Visit Note', 'missed'), 'PTA Missed Visit');
    expect(scheduleVisitLabel('PT', 'Physical Therapy Discharge Visit Note', 'pending'), 'PT Discipline DC');
    expect(scheduleVisitLabel('ST', 'OASIS ST Discharge', 'pending'), 'ST DC OASIS');
    expect(scheduleVisitLabel('ST', 'Speech Therapy Reassessment', 'pending'), 'ST Re-eval');
    expect(scheduleVisitLabel('RN', 'Supervisory Notes', 'completed'), 'RN Supervisory');
    expect(scheduleVisitLabel('HHA', 'Home Health Aide Visit Note', 'completed'), 'HHA Revisit');
  });

  test('only the weeks of the episode are shown, Sunday first', () {
    // Episode 11/15/2026 (a Sunday) – 01/13/2027 (a Wednesday).
    expect(scheduleGridStart(DateTime(2026, 11, 15)), DateTime(2026, 11, 15));
    expect(scheduleGridEnd(DateTime(2027, 1, 13)), DateTime(2027, 1, 16));
    expect(scheduleGridStart(DateTime(2026, 11, 18)), DateTime(2026, 11, 15));
    expect(scheduleGridEnd(DateTime(2027, 1, 16)), DateTime(2027, 1, 16));
  });

  test('zones from the start: green 6, red 25, yellow 24, purple 5 (recert days 56-60)', () {
    final from = DateTime(2026, 11, 15), to = DateTime(2027, 1, 13);
    ScheduleZone z(DateTime d) => scheduleZoneOf(d, from, to);
    expect(z(DateTime(2026, 11, 14)), ScheduleZone.outside);
    expect(z(DateTime(2026, 11, 15)), ScheduleZone.evalWindow);
    expect(z(DateTime(2026, 11, 20)), ScheduleZone.evalWindow);
    expect(z(DateTime(2026, 11, 21)), ScheduleZone.first30);
    expect(z(DateTime(2026, 12, 15)), ScheduleZone.first30);
    expect(z(DateTime(2026, 12, 16)), ScheduleZone.second30);
    expect(z(DateTime(2027, 1, 8)), ScheduleZone.second30);
    // Day 56 to day 60, the episode's last day.
    expect(z(DateTime(2027, 1, 9)), ScheduleZone.recertWindow);
    expect(z(DateTime(2027, 1, 13)), ScheduleZone.recertWindow);
    expect(z(DateTime(2027, 1, 14)), ScheduleZone.outside);

    final counts = <ScheduleZone, int>{};
    for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
      counts.update(z(d), (n) => n + 1, ifAbsent: () => 1);
    }
    expect(counts[ScheduleZone.evalWindow], 6);
    expect(counts[ScheduleZone.first30], 25);
    expect(counts[ScheduleZone.second30], 24);
    expect(counts[ScheduleZone.recertWindow], 5);
    expect(counts[ScheduleZone.afterRecert], isNull);
    expect(scheduleZoneStart(from, ScheduleZone.second30), DateTime(2026, 12, 16));
    expect(scheduleZoneStart(from, ScheduleZone.recertWindow), DateTime(2027, 1, 9));
  });

  test('"Start of 2nd 30 days" is episode day 31, the 2nd billing period', () {
    expect(scheduleSecondPeriodStart(DateTime(2026, 11, 15)), DateTime(2026, 12, 15));
    expect(scheduleSecondPeriodStart(DateTime(2027, 1, 14)), DateTime(2027, 2, 13));
  });

}
