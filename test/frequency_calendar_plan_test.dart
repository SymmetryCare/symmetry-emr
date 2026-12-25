import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';

DateTime d(int month, int day, [int year = 2026]) => DateTime(year, month, day);

void main() {
  group('calendar days (7.3.2)', () {
    test('the episode, in whole weeks from Sunday', () {
      // Episode Wed Dec 2, 2026 - Sun Jan 31, 2027 (60 days).
      final days = frequencyCalendarDays(d(12, 23),
          episodeStart: d(12, 2), episodeEnd: d(1, 30, 2027));
      expect(days.first, d(11, 29)); // the Sunday before
      expect(days.last, d(1, 30, 2027)); // a Saturday
      expect(days.length % 7, 0);
      expect(days, contains(d(12, 2)));
    });

    test('60 days when the end is not known', () {
      final days = frequencyCalendarDays(d(12, 23), episodeStart: d(12, 6));
      expect(days.first, d(12, 6)); // a Sunday
      expect(days, contains(d(2, 3, 2027))); // day 60
      expect(days.last.weekday, DateTime.saturday);
    });

    test('no episode: from this month, at least 70 days, as before', () {
      final days = frequencyCalendarDays(d(12, 23));
      expect(days.first, d(11, 29));
      expect(days.length, greaterThanOrEqualTo(70));
      expect(days, contains(d(1, 31, 2027))); // end of next month
    });

    test('first and second 30 days', () {
      expect(episodePeriod(d(12, 1), d(12, 2)), 0);
      expect(episodePeriod(d(12, 2), d(12, 2)), 1);
      expect(episodePeriod(d(12, 31), d(12, 2)), 1); // day 30
      expect(episodePeriod(d(1, 1, 2027), d(12, 2)), 2); // day 31
      expect(episodePeriod(d(1, 30, 2027), d(12, 2), d(1, 30, 2027)), 2);
      expect(episodePeriod(d(1, 31, 2027), d(12, 2), d(1, 30, 2027)), 0);
      expect(episodePeriod(d(12, 5), null), 0);
    });
  });

  group("the patient's visits (7.3.3)", () {
    test('by day, each discipline once, in Plan of Care order', () {
      final byDay = disciplinesByDay([
        PatientDayVisit(d(12, 3), 'PT'),
        PatientDayVisit(d(12, 3), 'SN'),
        PatientDayVisit(d(12, 3), 'PT'),
        PatientDayVisit(d(12, 4), 'HHA'),
        PatientDayVisit(d(12, 4), ''),
      ]);
      expect(byDay, {
        d(12, 3): ['SN', 'PT'],
        d(12, 4): ['HHA'],
      });
    });
  });

  group('visit numbers continue (7.3.5)', () {
    final past = [
      for (final day in [1, 2, 3, 4, 8, 9]) PatientDayVisit(d(12, day), 'SN'),
      PatientDayVisit(d(12, 10), 'PT'),
    ];
    test('after 6 visits the next is 7', () {
      final picked = [d(12, 15), d(12, 17)];
      expect(plannedVisitNumber(d(12, 15), picked, past, 'SN'), 7);
      expect(plannedVisitNumber(d(12, 17), picked, past, 'SN'), 8);
    });
    test('other disciplines do not count', () {
      expect(plannedVisitNumber(d(12, 15), [d(12, 15)], past, 'PT'), 2);
      expect(plannedVisitNumber(d(12, 15), [d(12, 15)], past, 'OT'), 1);
    });
    test('a pick between visits follows those before it', () {
      expect(plannedVisitNumber(d(12, 5), [d(12, 5)], past, 'SN'), 5);
    });
  });

  group('who plots what (7.4.1-7.4.3)', () {
    test('own discipline: a frequency; assistants none', () {
      expect(plotRule('RN', 'SN'), PlotRule.frequency);
      expect(plotRule('PT', 'PT'), PlotRule.frequency);
      expect(plotRule('OT', 'OT'), PlotRule.frequency);
      expect(plotRule('ST', 'ST'), PlotRule.frequency);
      expect(plotRule('LVN', 'SN'), PlotRule.none);
      expect(plotRule('PTA', 'PT'), PlotRule.none);
    });

    test('HHA: RN, PT, OT and ST', () {
      for (final c in ['RN', 'PT', 'OT', 'ST']) {
        expect(plotRule(c, 'HHA'), PlotRule.frequency, reason: c);
      }
      expect(plotRule('MSW', 'HHA'), PlotRule.none);
    });

    test('an RN: one evaluation of another discipline, while none is ordered', () {
      expect(plotRule('RN', 'PT'), PlotRule.oneEvaluation);
      expect(plotRule('RN', 'MSW'), PlotRule.oneEvaluation);
      expect(plotRule('RN', 'PT', ordered: true), PlotRule.none);
      expect(plotRule('PT', 'OT'), PlotRule.none);
      expect(plotRule('PT', 'SN'), PlotRule.none);
    });

    test('an unknown clinician keeps every choice', () {
      expect(plotRule('', 'PT'), PlotRule.frequency);
      expect(plotRule('QA', 'SN'), PlotRule.frequency);
    });

    test('the note says why', () {
      expect(plotRuleNote(PlotRule.frequency, 'RN', 'SN'), '');
      expect(plotRuleNote(PlotRule.oneEvaluation, 'RN', 'PT'),
          'One PT evaluation visit only: it tells the office the patient needs PT.');
      expect(plotRuleNote(PlotRule.none, 'RN', 'PT', ordered: true),
          'PT is already ordered for this patient; its clinician plots its visits.');
      expect(plotRuleNote(PlotRule.none, 'PT', 'OT'), 'You plot visits for PT and HHA only.');
      expect(plotRuleNote(PlotRule.none, 'LVN', 'SN'), 'Only the RN plots visits.');
    });

    test('a click', () {
      final picked = [d(12, 3), d(12, 5)];
      expect(plotClick(PlotRule.frequency, picked, d(12, 4)), [d(12, 3), d(12, 4), d(12, 5)]);
      expect(plotClick(PlotRule.frequency, picked, d(12, 3)), [d(12, 5)]);
      expect(plotClick(PlotRule.oneEvaluation, [], d(12, 4)), [d(12, 4)]);
      expect(plotClick(PlotRule.oneEvaluation, [d(12, 4)], d(12, 6)), [d(12, 6)]);
      expect(plotClick(PlotRule.oneEvaluation, [d(12, 4)], d(12, 4)), isEmpty);
      expect(plotClick(PlotRule.none, picked, d(12, 9)), picked);
    });
  });

  test('request the assistant to follow (7.4.5)', () {
    expect(followRequestFor('SN', 'RN'), 'LVN');
    expect(followRequestFor('SN', ''), 'LVN');
    expect(followRequestFor('PT', 'PT'), 'PTA');
    expect(followRequestFor('PT', 'RN'), isNull); // only a PT completing the form
    expect(followRequestFor('OT', 'OT'), 'COTA');
    expect(followRequestFor('OT', 'PT'), isNull);
    expect(followRequestFor('HHA', 'RN'), isNull);
    expect(followRequestFor('ST', 'ST'), isNull);
  });

  group("supervisor's visits (Dec 21 call, 3.2.3)", () {
    test('a 30-day frequency: the last only', () {
      final days = [for (var i = 1; i <= 30; i += 3) d(12, i)]; // Dec 1 - Dec 28
      expect(supervisorVisitDays(days), {d(12, 28)});
    });

    test('past day 30: also the one nearest day 30', () {
      // From Dec 1, day 30 is Dec 30.
      final days = [d(12, 1), d(12, 15), d(12, 29), d(1, 2, 2027), d(1, 26, 2027)];
      expect(supervisorVisitDays(days), {d(12, 29), d(1, 26, 2027)});
    });

    test('days count from the episode start', () {
      // Episode from Nov 28: day 30 is Dec 27, nearer Dec 26 than Dec 29.
      final days = [d(12, 1), d(12, 26), d(12, 29), d(1, 20, 2027)];
      expect(supervisorVisitDays(days, episodeStart: d(11, 28)), {d(12, 26), d(1, 20, 2027)});
      // Without it, from the first visit: Dec 29 is day 29.
      expect(supervisorVisitDays(days), {d(12, 29), d(1, 20, 2027)});
    });

    test('a tie: the earlier', () {
      final days = [d(12, 1), d(12, 29), d(12, 31), d(1, 20, 2027)]; // days 28, 30
      expect(supervisorVisitDays(days), {d(12, 29), d(1, 20, 2027)});
    });

    test('one or two visits', () {
      expect(supervisorVisitDays([]), isEmpty);
      expect(supervisorVisitDays([d(12, 1)]), {d(12, 1)});
      // Past day 30, the first is the one nearest day 30.
      expect(supervisorVisitDays([d(12, 1), d(1, 20, 2027)]), {d(12, 1), d(1, 20, 2027)});
    });
  });

  group('Disciplines list frequency', () {
    // The screenshot's patient: SN on Dec 23, 26, 28; RD on Dec 10, 24, Jan 7.
    final scheduled = [
      PatientDayVisit(d(12, 23), 'SN'),
      PatientDayVisit(d(12, 26), 'SN'),
      PatientDayVisit(d(12, 28), 'SN'),
      PatientDayVisit(d(12, 10), 'RD'),
      PatientDayVisit(d(12, 24), 'RD'),
      PatientDayVisit(d(1, 7, 2027), 'RD'),
      PatientDayVisit(d(12, 10), 'HHA'),
    ];

    test('scheduled visits count with nothing picked', () {
      expect(disciplineFrequency('SN', scheduled, const []), '2W1, 1W1');
      expect(disciplineFrequency('RD', scheduled, const []), '1W1, 1W1, 1W1');
      expect(disciplineFrequency('PT', scheduled, const []), '');
    });

    test('picked days add to the scheduled ones; a day in both counts once',
        () {
      expect(
          disciplineFrequency('SN', scheduled, [d(12, 23), d(12, 29), d(12, 30)]),
          '2W1, 3W1');
      expect(disciplineFrequency('PT', scheduled, [d(12, 23), d(12, 24)]), '2W1');
    });
  });

  group('how many days a frequency needs (task list 1.5)', () {
    const rnEval = 300547007, ptRecert = 480808008;
    test('an RN plots one PT or OT evaluation day', () {
      expect(frequencyDaysValid(rnEval, 'PT', 1), isTrue);
      expect(frequencyDaysValid(rnEval, 'OT', 1), isTrue);
    });
    test("the form's own discipline and HHA need two or more", () {
      expect(frequencyDaysValid(rnEval, 'RN', 1), isFalse);
      expect(frequencyDaysValid(rnEval, 'LVN', 1), isFalse);
      expect(frequencyDaysValid(rnEval, 'HHA', 1), isFalse);
      expect(frequencyDaysValid(ptRecert, 'PTA', 1), isFalse);
      expect(frequencyDaysValid(ptRecert, 'PT', 2), isTrue);
    });
    test('none picked is fine; an unknown question keeps the old rule', () {
      expect(frequencyDaysValid(rnEval, 'RN', 0), isTrue);
      expect(frequencyDaysValid(12345, 'PT', 1), isFalse);
    });
  });
}
