class PatientFormStaffData {
  final int employeeId;
  final String name;
  final String? imgurl;
  final EmployeeTypeData employeeType;
  final int totalTaskCount;
  final ZoneData zone;
  final NextScheduledPtoData? nextScheduledPto;

  PatientFormStaffData({
    required this.employeeId,
    required this.name,
    this.imgurl,
    required this.employeeType,
    required this.totalTaskCount,
    required this.zone,
    this.nextScheduledPto,
  });
}

class EmployeeTypeData {
  final int employeeTypeId;
  final String employeeType;
  final String abbreviation;
  final String? color;

  EmployeeTypeData({
    required this.employeeTypeId,
    required this.employeeType,
    required this.abbreviation,
    this.color,
  });
}

class ZoneData {
  final int zoneId;
  final String? zoneName;

  ZoneData({
    required this.zoneId,
    this.zoneName,
  });
}

class NextScheduledPtoData {
  final int id;
  final String startDate;
  final String endDate;
  final String? reason;

  NextScheduledPtoData({
    required this.id,
    required this.startDate,
    required this.endDate,
    this.reason,
  });
}

// Matches actual API response keys exactly: data, total, page, limit, totalPages.
// (Old itemsCount/pageSize/nextPage/previousPage keys don't exist in the real
// response — this was silently returning 0/null every time.)
class PatientFormStaffResponseData {
  final List<PatientFormStaffData> data;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  PatientFormStaffResponseData({
    required this.data,
    this.total      = 0,
    this.page       = 1,
    this.limit      = 10,
    this.totalPages = 0,
  });
}