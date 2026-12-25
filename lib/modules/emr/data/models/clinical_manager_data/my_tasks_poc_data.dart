class PocResponseData {
  final List<PocData>? data;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  PocResponseData({
    required this.data,
    this.total      = 0,
    this.page       = 1,
    this.limit      = 20,
    this.totalPages = 0,
  });
}

class PocData {
  final int patientFormId;
  final int formId;
  final String formName;
  final String status;
  final String createdAt;
  final String updatedAt;
  final String? dateOfSubmission;
  final PocPatientData patient;
  final PocClinicianData? clinician;
  final PocStaffData? qa;
  final PocStaffData? codingStaff;
  final List<PocSubFormData> subForms;
  final List<PocStatusHistoryData> statusHistory;

  PocData({
    required this.patientFormId,
    required this.formId,
    required this.formName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.dateOfSubmission,
    required this.patient,
    this.clinician,
    this.qa,
    this.codingStaff,
    required this.subForms,
    required this.statusHistory,
  });
}

class PocPatientData {
  final int ptId;
  final String name;
  final int mrn;
  final String chartNo;
  final String imgurl;
  final String rptiInsuranceProvider;
  final int fkPtPrimaryDiagnosis;
  final PocDiagnosisData? primaryDiagnosis;

  PocPatientData({
    required this.ptId,
    required this.name,
    required this.mrn,
    required this.chartNo,
    required this.imgurl,
    required this.rptiInsuranceProvider,
    required this.fkPtPrimaryDiagnosis,
    this.primaryDiagnosis,
  });
}

class PocDiagnosisData {
  final int dgnId;
  final String dgnName;
  final String dgnCode;

  PocDiagnosisData({
    required this.dgnId,
    required this.dgnName,
    required this.dgnCode,
  });
}

class PocClinicianData {
  final int staffId;
  final String name;
  final String imgurl;
  final String color;
  final String abbreviation;
  final String? timelyFilingDeadline;

  PocClinicianData({
    required this.staffId,
    required this.name,
    required this.imgurl,
    required this.color,
    required this.abbreviation,
    this.timelyFilingDeadline,
  });
}

class PocStaffData {
  final int staffId;
  final String name;
  final String color;
  final String abbreviation;
  final String? timelyFilingDeadline;

  PocStaffData({
    required this.staffId,
    required this.name,
    required this.color,
    required this.abbreviation,
    this.timelyFilingDeadline,
  });
}

class PocSubFormData {
  final int id;
  final int subFormId;
  final String subFormName;
  final bool isFilled;

  PocSubFormData({
    required this.id,
    required this.subFormId,
    required this.subFormName,
    required this.isFilled,
  });
}

class PocStatusHistoryData {
  final String fromStatus;
  final String toStatus;
  final String? note;
  final PocChangedByData changedBy;
  final String changedAt;

  PocStatusHistoryData({
    required this.fromStatus,
    required this.toStatus,
    this.note,
    required this.changedBy,
    required this.changedAt,
  });
}

class PocChangedByData {
  final int employeeId;
  final String name;

  PocChangedByData({
    required this.employeeId,
    required this.name,
  });
}