class DashboardReportsSettingsData {
  final int employeeId;
  final String role;
  final DashboardSettingsData settings;

  DashboardReportsSettingsData({
    required this.employeeId,
    required this.role,
    required this.settings,
  });
}

class DashboardSettingsData {
  final bool widgets;
  final bool medicationManagement;
  final bool dyspnea;
  final bool dischargeFunction;
  final bool clinicalGrouping;
  final bool comorbidityAdjustment;
  final bool functionalImpairment;
  final bool qaSummary;
  final bool qaStaffPerformance;
  final bool ongoingCorrections;

  DashboardSettingsData({
    required this.widgets,
    required this.medicationManagement,
    required this.dyspnea,
    required this.dischargeFunction,
    required this.clinicalGrouping,
    required this.comorbidityAdjustment,
    required this.functionalImpairment,
    required this.qaSummary,
    required this.qaStaffPerformance,
    required this.ongoingCorrections,
  });
}