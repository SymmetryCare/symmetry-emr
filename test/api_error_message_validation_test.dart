import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

void main() {
  const pta = 'A PTA can\'t do Start of Care OASIS visits ("SOC").';
  const plan =
      'A PTA works under a PT plan of care, but no PT clinician is on the case and no PT evaluation or SOC is scheduled before this visit.';

  test('a clinician validation 409 shows its blocking issues, however long', () {
    final body = {
      'statusCode': 409,
      'message': '$pta $plan',
      'code': 'CLINICIAN_NOT_PERMITTED',
      'issues': [
        {'code': 'CLINICIAN_NOT_PERMITTED', 'severity': 'BLOCK', 'message': pta},
        {'code': 'ASSISTANT_WITHOUT_PLAN', 'severity': 'BLOCK', 'message': plan},
        {'code': 'NO_QUALIFYING_DISCIPLINE', 'severity': 'WARN', 'message': 'Only HHA left.'},
      ],
    };
    expect(friendlyStatusError(409, body), '$pta\n$plan');
  });

  test('the popup keeps each line and judges them one by one', () {
    expect(polishPopupMessage('$pta\n$plan'), '$pta\n$plan');
    expect(polishPopupMessage('$pta\nTypeError: x is undefined'), 'Something went wrong. Please try again.');
    expect(polishPopupMessage('Saved  successfully!!', kind: StatusKind.success), 'Saved successfully!');
    expect(polishPopupMessage('Zone Added Successfully\nThank You.', kind: StatusKind.success), 'Zone added successfully.');
    expect(polishPopupMessage('x' * 300), 'Something went wrong. Please try again.');
  });

  test('other 409s are as before', () {
    expect(friendlyStatusError(409, {'message': 'This patient is already in Intake.'}), 'This patient is already in Intake.');
    expect(friendlyStatusError(409, {'message': 'x' * 300}), 'This already exists or has already been done. Refresh to see the latest.');
    expect(friendlyStatusError(409, {'issues': [], 'message': 'Conflict'}), 'This already exists or has already been done. Refresh to see the latest.');
  });
}
