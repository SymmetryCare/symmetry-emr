import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

void main() {
  test('visits get short names, as in the design', () {
    expect(scheduleVisitLabel('OT', 'Occupational Therapy Visit Note', 'pending'), 'OT Revisit');
    expect(scheduleVisitLabel('PT', 'SOC', 'completed'), 'PT SOC');
    expect(scheduleVisitLabel('RN', 'OASIS RN Resumption Of Care', 'pending'), 'RN ROC');
    expect(scheduleVisitLabel('RN', 'OASIS RN Recert', 'pending'), 'RN Recert');
    expect(scheduleVisitLabel('RN', 'OASIS RN ROC/Recert', 'pending'), 'RN ROC/Recert');
    expect(scheduleVisitLabel('OT', 'OASIS OT ROC/RECERT', 'pending'), 'OT ROC/Recert');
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

  test('zones from the start: green 6, red 24, yellow 25, purple 5 (recert days 56-60)', () {
    final from = DateTime(2026, 11, 15), to = DateTime(2027, 1, 13);
    ScheduleZone z(DateTime d) => scheduleZoneOf(d, from, to);
    expect(z(DateTime(2026, 11, 14)), ScheduleZone.outside);
    expect(z(DateTime(2026, 11, 15)), ScheduleZone.evalWindow);
    expect(z(DateTime(2026, 11, 20)), ScheduleZone.evalWindow);
    expect(z(DateTime(2026, 11, 21)), ScheduleZone.first30);
    // Day 30 is the last of the 1st 30 days, day 31 the first of the 2nd.
    expect(z(DateTime(2026, 12, 14)), ScheduleZone.first30);
    expect(z(DateTime(2026, 12, 15)), ScheduleZone.second30);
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
    expect(counts[ScheduleZone.first30], 24);
    expect(counts[ScheduleZone.second30], 25);
    expect(counts[ScheduleZone.recertWindow], 5);
    expect(counts[ScheduleZone.afterRecert], isNull);
    expect(scheduleZoneStart(from, ScheduleZone.second30), DateTime(2026, 12, 15));
    expect(scheduleZoneStart(from, ScheduleZone.recertWindow), DateTime(2027, 1, 9));
  });

  test('"Start of 2nd 30 days" is episode day 31, the first 2nd 30 days colour', () {
    // The episode seen on the 23 Dec call: 12/19/2026 – 02/16/2027.
    final from = DateTime(2026, 12, 19), to = DateTime(2027, 2, 16);
    expect(scheduleSecondPeriodStart(from), DateTime(2027, 1, 18));
    expect(scheduleZoneOf(DateTime(2027, 1, 17), from, to), ScheduleZone.first30);
    expect(scheduleZoneOf(DateTime(2027, 1, 18), from, to), ScheduleZone.second30);
    expect(scheduleSecondPeriodStart(DateTime(2026, 11, 15)), DateTime(2026, 12, 15));
    expect(scheduleSecondPeriodStart(DateTime(2027, 1, 14)), DateTime(2027, 2, 13));
  });

}
