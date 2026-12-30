import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/note_assignee_rules.dart';

AssignedTo staff(int id, String name, String role) => AssignedTo(
      assignmentId: id,
      staffId: id,
      name: name,
      imgUrl: '',
      role: role,
      color: '',
      abbreviation: '',
      assignedAt: '',
    );

void main() {
  group('formQaState', () {
    test('submitted but not reviewed yet is QA Pending', () {
      expect(formQaState('SUBMITTED_BY_CLINICIAN'), QaState.pending);
      expect(formQaState('UNDER_QA_REVIEW'), QaState.pending);
      expect(formQaState('CORRECTED'), QaState.pending);
      // Coding comes before QA: a form the coder sent back and the clinician fixed is not QA'd yet.
      expect(formQaState('CODER_CORRECTED'), QaState.pending);
    });
    test('QA approved and later stages are QA done', () {
      for (final s in ['QA_APPROVED', 'ASSIGNED_TO_CODER', 'COMPLETED']) {
        expect(formQaState(s), QaState.approved, reason: s);
      }
      expect(formQaState('qa approved'), QaState.approved);
    });
    test('not submitted or back with the clinician shows no QA badge', () {
      for (final s in ['PENDING', 'ASSIGNED_TO_CLINICIAN', 'SENT_FOR_CORRECTION', 'CODER_SENT_FOR_CORRECTION', null, '']) {
        expect(formQaState(s), QaState.none, reason: '$s');
      }
    });
  });

  group('noteProvider', () {
    test('skips the QA Coordinator listed first after submit', () {
      final list = [
        staff(3, 'Coder', 'Certified Coder'),
        staff(2, 'QA', 'QA Coordinator'),
        staff(1, 'Author', 'Registered Nurse'),
      ];
      expect(noteProvider(list)?.name, 'Author');
    });
    test('falls back to the first assignment, or null', () {
      expect(noteProvider([staff(2, 'QA', 'QA Coordinator')])?.name, 'QA');
      expect(noteProvider([]), isNull);
    });
  });
}
