import 'package:flutter/widgets.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';

import 'lupa_rules.dart';
import 'new_discipline/new_discipline_data.dart';

/// [episode] with its LUPA thresholds; null when the backend sends none
/// (Medicare not primary, OASIS not finished) or it can't be loaded.
Future<LupaEpisode?> loadLupaOf(BuildContext context, int patientId,
    EpisodeChartDropdownData? episode) async {
  final start = parseServerDate(episode?.episodeFrom);
  if (episode == null || start == null) return null;
  final lupa = await getLupa(context, patientId, episode.ptEpisodeId);
  if (lupa == null) return null;
  final result = LupaEpisode(
    start: start,
    end: parseServerDate(episode.episodeTo),
    first30Threshold: lupa.first30.threshold,
    second30Threshold: lupa.second30.threshold,
  );
  return result.hasThreshold ? result : null;
}

/// [loadLupaOf] the patient's episode in effect.
Future<LupaEpisode?> loadPatientLupa(
    BuildContext context, int patientId) async {
  try {
    final episodes = await getEpisodeChartDropdown(context, patientId);
    if (!context.mounted) return null;
    return await loadLupaOf(context, patientId, episodeInEffect(episodes));
  } catch (e) {
    debugPrint('loadPatientLupa error: $e');
    return null;
  }
}
