import 'package:flutter/material.dart';

import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_setting_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/clanical_setting_repo.dart';

Future<DashboardReportsSettingsData?> getDashboardReportsSettings(BuildContext context) async {
  try {
    final response = await Api(context).get(
      path: DashboardReportsRepository.getSettings,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      final s = data['settings'];
      print("Response:::::${response}");
      return DashboardReportsSettingsData(
        employeeId: data['employeeId'],
        role: data['role'],
        settings: DashboardSettingsData(
          widgets:               s['widgets'],
          medicationManagement:  s['medication_management'],
          dyspnea:               s['dyspnea'],
          dischargeFunction:     s['discharge_function'],
          clinicalGrouping:      s['clinical_grouping'],
          comorbidityAdjustment: s['comorbidity_adjustment'],
          functionalImpairment:  s['functional_impairment'],
          qaSummary:             s['qa_summary'],
          qaStaffPerformance:    s['qa_staff_performance'],
          ongoingCorrections:    s['ongoing_corrections'],
        ),
      );
    } else {
      print('Api Error');
      return null;
    }
  } catch (e) {
    print("Error $e");
    return null;
  }
}