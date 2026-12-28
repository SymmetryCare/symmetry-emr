import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_rules.dart';

void main() {
  // 11/15/2026 - 01/13/2027: first 30 to 12/14, second 30 from 12/15.
  final start = DateTime(2026, 11, 15);
  final episode = LupaEpisode(
    start: start,
    end: DateTime(2027, 1, 13),
    first30Threshold: 5,
    second30Threshold: 3,
  );
  final today = DateTime(2026, 11, 16);
  DateTime n(int day) => DateTime(2026, 11, 14 + day); // episode day

  List<String> texts(List<LupaRisk> risks) => [for (final r in risks) r.text];

  group('lupaRisks', () {
    test('each period under its own threshold', () {
      expect(
        texts(lupaRisks(episode, [n(1), n(10), n(30), n(31)], today: today)),
        ['1st 30 days: 3 of 5 visits', '2nd 30 days: 1 of 3 visits'],
      );
    });

    test('gone once the period has enough visits', () {
      final days = [n(1), n(2), n(3), n(4), n(30), n(31), n(45), n(60)];
      expect(lupaRisks(episode, days, today: today), isEmpty);
    });

    test('a period with no visit is not billed, so no LUPA', () {
      expect(
        lupaRisks(episode, [n(1), n(2), n(3), n(4), n(5)], today: today),
        isEmpty,
      );
    });

    test('days outside the episode do not count', () {
      expect(
        texts(lupaRisks(episode, [n(0), n(31), n(61)], today: today)),
        ['2nd 30 days: 1 of 3 visits'],
      );
    });

    test('a period already over is left out', () {
      expect(
        texts(lupaRisks(episode, [n(1), n(31)], today: n(31))),
        ['2nd 30 days: 1 of 3 visits'],
      );
      // Its last day still counts.
      expect(lupaRisks(episode, [n(1)], today: n(30)), hasLength(1));
    });

    test('no threshold: never a warning', () {
      expect(lupaRisks(null, [n(1)], today: today), isEmpty);
      expect(lupaRisks(LupaEpisode(start: start), [n(1)], today: today), isEmpty);
      expect(
        lupaRisks(LupaEpisode(start: start, first30Threshold: 0), [n(1)],
            today: today),
        isEmpty,
      );
    });
  });

  group('plannedVisitDays', () {
    final scheduled = [
      PatientDayVisit(n(1), 'SN', completed: true),
      PatientDayVisit(n(3), 'SN', missed: true),
      PatientDayVisit(n(5), 'SN'),
      PatientDayVisit(n(5), 'PT'),
    ];

    test('schedule plus picks, all disciplines, a day in both once', () {
      final days = plannedVisitDays(
          scheduled, {'SN': [n(5), n(8)], 'OT': [n(8)]}, today: today);
      expect(days..sort(), [n(1), n(5), n(5), n(8), n(8)]);
    });

    test('Edit Frequencies: an open visit taken off no longer counts', () {
      final days = plannedVisitDays(scheduled, {'SN': [n(8)], 'PT': [n(5)]},
          replacesOpen: true, today: today);
      expect(days..sort(), [n(1), n(5), n(8)]);
    });
  });

  group('LupaData.fromJson', () {
    Map<String, dynamic> json({Object? medicare, Object? t1, Object? t2}) => {
          'episode': {'pt_episodeId': 9, 'episodeFrom': 'a', 'episodeTo': 'b'},
          if (medicare != null) 'isMedicare': medicare,
          'first30': {'completedVisits': 3, 'totalVisits': 6, 'threshold': t1},
          'second30': {'completedVisits': 0, 'totalVisits': 2, 'threshold': t2},
        };

    test('thresholds per period', () {
      final l = LupaData.fromJson(json(medicare: true, t1: 5, t2: 3))!;
      expect((l.first30.completedVisits, l.first30.threshold), (3, 5));
      expect((l.second30.totalVisits, l.second30.threshold), (2, 3));
    });

    test('none from the backend, or not Medicare: no threshold', () {
      expect(LupaData.fromJson(json())!.first30.threshold, isNull);
      expect(LupaData.fromJson(json(t1: 5, t2: null))!.second30.threshold, isNull);
      expect(
          LupaData.fromJson(json(medicare: false, t1: 5, t2: 3))!.first30.threshold,
          isNull);
      expect(LupaData.fromJson('x'), isNull);
    });
  });
}
