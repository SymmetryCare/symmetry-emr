import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

void main() {
  test('missing values show N/A, not a dash', () {
    for (final v in [null, '', '  ', '-', '--', '—', 'null']) {
      expect(orEmpty(v), 'N/A', reason: 'value: $v');
    }
  });

  test('real values are kept (trimmed)', () {
    expect(orEmpty(' Aetna '), 'Aetna');
    expect(orEmpty('-5'), '-5');
  });

  test('custom fallback for unassigned provider', () {
    expect(orEmpty(null, fallback: kUnassigned), 'Unassigned');
  });
}
