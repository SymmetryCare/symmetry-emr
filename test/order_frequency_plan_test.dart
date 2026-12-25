import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_frequency_plan.dart';

/// Physician Order → Edit Frequencies (task list 1.9).
void main() {
  DateTime d(int month, int day) => DateTime(2027, month, day);

  test('the plan before: open days from today, by discipline', () {
    final plan = currentFrequencyPlan([
      PatientDayVisit(d(1, 2), 'SN'), // before today
      PatientDayVisit(d(1, 4), 'SN'),
      PatientDayVisit(d(1, 6), 'SN', completed: true),
      PatientDayVisit(d(1, 8), 'SN'),
      PatientDayVisit(d(1, 5), 'PT', missed: true),
      PatientDayVisit(d(1, 7), 'PT'),
    ], d(1, 3));
    expect(plan, {
      'SN': [d(1, 4), d(1, 8)],
      'PT': [d(1, 7)],
    });
  });

  test('only the disciplines changed are written, as the server reads them', () {
    final before = {
      'SN': [d(1, 4), d(1, 6), d(1, 8)],
      'PT': [d(1, 5)],
      'OT': [d(1, 7)],
    };
    final after = {
      'SN': [d(1, 4), d(1, 11)],
      'PT': [d(1, 5)],
      'OT': <DateTime>[],
    };
    final detail = orderFrequencyDetail(after, before);
    expect(detail, startsWith('SN '));
    expect(detail, contains(': 01/04/2027, 01/11/2027'));
    expect(detail, endsWith('; OT: no visits'));
    expect(detail, isNot(contains('PT')));
    expect(orderFrequencyDetail(before, before), '');
  });

  test('a detail read back gives the same plan; other details are not plans', () {
    final detail = orderFrequencyDetail({
      'SN': [d(1, 4), d(1, 11)],
      'OT': <DateTime>[],
    }, {
      'OT': [d(1, 7)],
    });
    expect(parseOrderFrequencyDetail(detail), {
      'SN': [d(1, 4), d(1, 11)],
      'OT': <DateTime>[],
    });
    expect(parseOrderFrequencyDetail('Visit scheduled for 12/22/2026'), isEmpty);
    expect(parseOrderFrequencyDetail('Reviewed on the frequency calendar'), isEmpty);
  });
}
