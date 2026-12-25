// lib/data/repository/poc/poc_repository.dart

class PocRepository {
  static String _poc = '/patient-form/manager/poc';

  static String getPoc({
    String? search,
    String? formType,
    String? formDateFrom,
    String? formDateTo,
    int? clinicianId,
    String? submissionDateFrom,
    String? submissionDateTo,
    int? codingStaffId,
    int? qaStaffId,
    String? status,
    int page = 1,
    int limit = 20,
  }) {
    final params = <String, String>{};
    if (search != null) params['search'] = search;
    if (formType != null) params['formType'] = formType;
    if (formDateFrom != null) params['formDateFrom'] = formDateFrom;
    if (formDateTo != null) params['formDateTo'] = formDateTo;
    if (clinicianId != null) params['clinicianId'] = clinicianId.toString();
    if (submissionDateFrom != null) params['submissionDateFrom'] = submissionDateFrom;
    if (submissionDateTo != null) params['submissionDateTo'] = submissionDateTo;
    if (codingStaffId != null) params['codingStaffId'] = codingStaffId.toString();
    if (qaStaffId != null) params['qaStaffId'] = qaStaffId.toString();
    if (status != null) params['status'] = status;
    params['page'] = page.toString();
    params['limit'] = limit.toString();

    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return '$_poc?$query';
  }
}