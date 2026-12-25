// lib/app/services/api/repository/clinical_manager_repo/clinical_my_clinical_repo.dart

class PatientFormStaffRepository {
  static String _patientFormStaff = '/patient-form/staff';

  static String getStaff = _patientFormStaff;

  static String getStaffByType({required String type}) =>
      '$_patientFormStaff?type=$type';
}