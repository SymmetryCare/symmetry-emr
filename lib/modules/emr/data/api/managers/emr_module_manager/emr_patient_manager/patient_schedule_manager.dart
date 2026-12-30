import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/emr_patient_repo/patient_schedule_repo.dart';

// ── Episode Chart Dropdown ────────────────────────────────────────────────────
Future<List<EpisodeChartDropdownData>> getEpisodeChartDropdown(
    BuildContext context,
    int ptId,
    ) async {
  List<EpisodeChartDropdownData> itemsList = [];
  try {
    final response = await Api(context).get(
      path: PatientScheduleModuleRepository.chartDropdown(ptId: ptId),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      for (var item in response.data) {
        itemsList.add(
          EpisodeChartDropdownData(
            ptEpisodeId: item['pt_episodeId'],
            episodeId:   item['episode_id'],
            chartId:     item['chart_id'],
            label:       item['label'] ?? '',
            episodeFrom: item['episodeFrom'] ?? '',
            episodeTo:   item['episodeTo'] ?? '',
            isCurrent:   item['is_current'] == true,
            displayLabel: item['display_label'] ?? '',
          ),
        );
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return itemsList;
  } catch (e) {
    print("Error $e");
    return itemsList;
  }
}

// ── LUPA ──────────────────────────────────────────────────────────────────────
Future<LupaData?> getLupa(
    BuildContext context,
    int ptId,
    int ptEpisodeId,
    ) async {
  try {
    final response = await Api(context).get(
      path: PatientScheduleModuleRepository.lupa(
        ptId: ptId,
        ptEpisodeId: ptEpisodeId,
      ),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return LupaData.fromJson(response.data);
    } else {
      print('Api Error');
      return null;
    }
  } catch (e) {
    print("Error $e");
    return null;
  }
}

// ── Patient Daily Visit List ──────────────────────────────────────────────────
Future<List<PatientDailyVisitData>> getPatientDailyVisitList(
    BuildContext context,
    int ptId,
    String date,
    ) async {
  List<PatientDailyVisitData> itemsList = [];
  try {
    final response = await Api(context).get(
      path: PatientScheduleModuleRepository.dailyList(ptId: ptId, date: date),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      for (final item in response.data) {
        if (item is Map) {
          itemsList.add(PatientDailyVisitData.fromJson(item.cast<String, dynamic>()));
        }
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return itemsList;
  } catch (e) {
    print("Error $e");
    return itemsList;
  }
}

// ── Patient Schedule ──────────────────────────────────────────────────────────
Future<PatientScheduleData?> getPatientSchedule(
    BuildContext context,
    int ptId,
    int ptEpisodeId,
    ) async {
  try {
    final response = await Api(context).get(
      path: PatientScheduleModuleRepository.patientSchedule(
        ptId: ptId,
        ptEpisodeId: ptEpisodeId,
      ),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final ep = response.data['episode'];

      List<PatientScheduleVisitData> visitsList = [];
      for (final item in response.data['visits']) {
        // No date: it has no day to show on.
        if (item is Map && item['visitDate'] != null) {
          visitsList.add(PatientScheduleVisitData.fromJson(item.cast<String, dynamic>()));
        }
      }

      print("Response:::::${response}");
      return PatientScheduleData(
        episode: PatientScheduleEpisodeData(
          ptEpisodeId:  ep['pt_episodeId'],
          ptId:         ep['pt_id'],
          chartId:      ep['chart_id'],
          episodeId:    ep['episode_id'],
          episodeFrom:  ep['episodeFrom'],
          episodeTo:    ep['episodeTo'],
          mid30DayDate: ep['mid30DayDate'],
        ),
        visits: visitsList,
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




