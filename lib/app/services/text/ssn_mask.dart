import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// A Social Security number as it is shown on screen: only the last four
/// digits, "XXX-XX-1234". N/A when there is none.
String maskedSsn(String? value) {
  if (isBlankValue(value)) return kEmptyValue;
  final digits = value!.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 4) return 'XXX-XX-XXXX';
  return 'XXX-XX-${digits.substring(digits.length - 4)}';
}
