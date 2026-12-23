import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';

void main() {
  List<DateTime> dec(List<int> days) => [for (final d in days) DateTime(2026, 12, d)];

  group('frequencySummary: visits per week × weeks', () {
    test("Jackie's example", () {
      expect(frequencySummary(dec([1, 2])), '2W1');
      expect(frequencySummary(dec([1, 2, 9, 11])), '2W2');
      expect(frequencySummary(dec([1, 2, 9, 11, 16, 23, 30])), '2W2, 1W3');
    });

    test('order of clicking and double days do not matter', () {
      expect(frequencySummary(dec([30, 11, 1, 23, 9, 2, 16, 16])), '2W2, 1W3');
    });

    test('only weeks in a row join', () {
      expect(frequencySummary(dec([1, 2, 9, 15, 16])), '2W1, 1W1, 2W1');
      expect(frequencySummary(dec([1, 15])), '1W1, 1W1');
    });

    test('weeks run Sunday to Saturday', () {
      expect(frequencySummary(dec([6, 12])), '2W1');
      expect(frequencySummary(dec([5, 6])), '1W2');
    });

    test('a week over New Year stays one week', () {
      expect(frequencySummary([DateTime(2026, 12, 29), DateTime(2027, 1, 1)]), '2W1');
      expect(frequencySummary([DateTime(2026, 12, 29), DateTime(2027, 1, 5)]), '1W2');
    });

    test('clock changes do not break a run', () {
      expect(frequencySummary([for (final d in [3, 10, 17, 24]) DateTime(2027, 3, d)]), '1W4');
    });

    test('no visits', () => expect(frequencySummary(const []), ''));
  });

  test('the discipline goes in front', () {
    expect(frequencyWithDiscipline('PT', '1w1'), 'PT 1W1');
    expect(frequencyWithDiscipline('HHA', '2W4'), 'HHA 2W4');
    expect(frequencyWithDiscipline('RN', '2w4, 1w4'), 'SN 2W4, 1W4');
    expect(frequencyWithDiscipline('LVN', '2W4'), 'SN 2W4');
    expect(frequencyWithDiscipline('PTA', '3w1'), 'PT 3W1');
    expect(frequencyWithDiscipline('COTA', '1w2'), 'OT 1W2');
    expect(frequencyWithDiscipline('AUD', '1w2'), 'AUD 1W2');
    expect(frequencyWithDiscipline('PT', '2w2, 1w3 eff 4/2/2025'), 'PT 2W2, 1W3 eff 4/2/2025');
    expect(frequencyWithDiscipline('PT', 'PT 2W2'), 'PT 2W2'); // not twice
    expect(frequencyWithDiscipline('PT', ''), '');
    expect(frequencyWithDiscipline('', '2w2'), '2W2');
  });

  test("only Jackie's disciplines are on the Plan of Care", () {
    for (final d in ['SN', 'RN', 'LVN', 'PT', 'PTA', 'OT', 'COTA', 'ST', 'MSW', 'HHA', 'RD', ' pt ']) {
      expect(isPlanOfCareDiscipline(d), isTrue, reason: d);
    }
    for (final d in ['AUD', 'BC', 'CH', 'CM', 'CDR', 'DME', 'ET', 'MD', '']) {
      expect(isPlanOfCareDiscipline(d), isFalse, reason: d);
    }
  });
}
