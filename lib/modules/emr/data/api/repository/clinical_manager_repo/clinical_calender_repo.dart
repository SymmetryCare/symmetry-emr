class ClinicianCalendarRepository {
  static String _base = '/patient-visits';
  static String _managerCalendar = '/manager/clinician-calendar';

  static String getClinicianCalendar({
    required String dateFrom,
    required String dateTo,
    String? clinicianIds,
  }) {
    String path = '$_base$_managerCalendar?date_from=$dateFrom&date_to=$dateTo';
    if (clinicianIds != null && clinicianIds.isNotEmpty) {
      path += '&clinician_ids=$clinicianIds';
    }
    return path;
  }
}