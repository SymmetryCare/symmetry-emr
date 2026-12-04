import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/emr_patient_repo/care_analysis_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/care_analysis_model.dart';

/// Loads the Care Analysis for a patient. Throws on failure so the caller
/// (FutureBuilder) can show an error state.
Future<CareAnalysisData> getCareAnalysis(
  BuildContext context, {
  required int ptId,
  int? episodeId,
  int? chartId,
}) async {
  final response = await Api(context).get(
    path: CareAnalysisRepository.patient(
      ptId: ptId,
      episodeId: episodeId,
      chartId: chartId,
    ),
  );
  if ((response.statusCode == 200 || response.statusCode == 201) &&
      response.data is Map) {
    return CareAnalysisData.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  }
  throw Exception('Care analysis request failed (${response.statusCode})');
}
