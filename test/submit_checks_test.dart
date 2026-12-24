import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/submit_warnings_popup.dart';

void main() {
  test('reads warnings and blocking from the submit-warnings body', () {
    final checks = SubmitChecks.fromJson({
      'warnings': ['No HHA care plan'],
      'blocking': ['M0080 is "1 - RN", but a PT is completing it: answer 2 - PT.'],
    });
    expect(checks.warnings, ['No HHA care plan']);
    expect(checks.blocking, ['M0080 is "1 - RN", but a PT is completing it: answer 2 - PT.']);
  });

  test('an older server (no blocking) or a bad body gives nothing to block', () {
    expect(SubmitChecks.fromJson({'warnings': ['x']}).blocking, isEmpty);
    expect(SubmitChecks.fromJson(null).warnings, isEmpty);
    expect(SubmitChecks.fromJson('oops').blocking, isEmpty);
  });
}
