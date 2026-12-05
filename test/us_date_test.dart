import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
void main() {
  test('us dates', () {
    expect(usDate(DateTime(2026, 12, 5)), '12/05/2026');
    expect(usDateText(DateTime(2026, 12, 5)), 'Dec 5, 2026');
    expect(usDateFromString('2026-12-05'), '12/05/2026');
    expect(usDateFromString('2026/12/05'), '12/05/2026');
    expect(usDateFromString('2026-12-05T00:00:00.000Z'), '12/05/2026');
    expect(usDateFromString('12-05-2026'), '12/05/2026');
    expect(usDateFromString('12/05/2026'), '12/05/2026');
    expect(usDateFromString(''), '--');
    expect(usDateFromString('abc'), 'abc');
  });
}
