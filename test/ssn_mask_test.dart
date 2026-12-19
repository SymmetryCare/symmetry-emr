import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/app/services/text/ssn_mask.dart';

void main() {
  test('only the last four digits of a Social Security number are shown', () {
    expect(maskedSsn('123-45-6789'), 'XXX-XX-6789');
    expect(maskedSsn('123456789'), 'XXX-XX-6789');
    expect(maskedSsn('12'), 'XXX-XX-XXXX');
    expect(maskedSsn(''), 'N/A');
    expect(maskedSsn(null), 'N/A');
  });

  test('an unpicked dropdown shows N/A', () {
    expect(pickedOrEmpty('Select'), 'N/A');
    expect(pickedOrEmpty(' select '), 'N/A');
    expect(pickedOrEmpty(''), 'N/A');
    expect(pickedOrEmpty('Female'), 'Female');
  });
}
