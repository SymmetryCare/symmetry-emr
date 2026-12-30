import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';

void main() {
  test('completed statuses, any casing', () {
    for (final s in [
      'COMPLETED', 'completed', 'Completed', ' SUBMITTED ', 'submitted',
      'SUBMITTED_BY_CLINICIAN', 'Submitted by clinician', 'QA_APPROVED',
      'ASSIGNED_TO_CODER', 'UNDER_QA_REVIEW', 'CODER_CORRECTED',
    ]) {
      expect(isFormStatusCompleted(s), isTrue, reason: s);
    }
  });

  test('pending statuses', () {
    for (final s in [
      '', null, 'IN_PROGRESS', 'ASSIGNED_TO_CLINICIAN', 'SENT_FOR_CORRECTION',
      'CODER_SENT_FOR_CORRECTION', 'pending',
    ]) {
      expect(isFormStatusCompleted(s), isFalse, reason: '$s');
    }
  });
}
