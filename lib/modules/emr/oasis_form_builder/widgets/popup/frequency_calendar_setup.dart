import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

import 'frequency_calendar_plan.dart';
import 'frequency_text.dart';
import 'lupa_load.dart';
import 'new_discipline/new_discipline_data.dart';

/// Manage Frequency's view of the form's patient: the episode in effect (else
/// the latest), the patient's visits in it, and the form clinician's
/// discipline. On a recert form ([recertFormIds]) it is the episode after the
/// one the recert visit is in: the recert is done in the last 5 days of an
/// episode, for the next 60. [FrequencyCalendarSetup.none] when the form can't
/// be loaded; without an episode, no visits.
Future<FrequencyCalendarSetup> loadFrequencyCalendarSetup(
    BuildContext context, int patientFormId) async {
  try {
    final form =
        await getPatientFormByPatientID(context, patientFormId: patientFormId);
    final patientId = form.patientId;
    if (patientId <= 0 || !context.mounted) return FrequencyCalendarSetup.none;
    final clinician = form.assignedTo.clinician.abbreviation.trim();

    final episodes = await getEpisodeChartDropdown(context, patientId);
    if (!context.mounted) return FrequencyCalendarSetup.none;

    if (recertFormIds.contains(form.formId)) {
      final closing = recertEpisode(episodes,
          chartId: form.chartId,
          episodeId: form.episodeId,
          visitDate: ClinicTime.parse(form.visitDate));
      final next = episodeAfter(closing);
      if (closing == null || next == null) {
        return FrequencyCalendarSetup(
            clinicianCode: clinician, nextEpisode: true);
      }
      // Its LUPA thresholds, once the server has created it.
      final created = episodes
          .where((e) =>
              e.chartId == closing.chartId &&
              parseServerDate(e.episodeFrom) == next.start)
          .firstOrNull;
      final lupaLoad = loadLupaOf(context, patientId, created);
      final earlierLoad = _loadVisits(
          context,
          patientId,
          parseServerDate(closing.episodeFrom) ??
              DateTime(next.start.year, next.start.month, next.start.day - 60),
          DateTime(next.start.year, next.start.month, next.start.day - 1));
      final visits =
          await _loadVisits(context, patientId, next.start, next.end);
      return FrequencyCalendarSetup(
        episodeStart: next.start,
        episodeEnd: next.end,
        visits: visits,
        earlierVisits: await earlierLoad,
        clinicianCode: clinician,
        lupa: await lupaLoad,
        nextEpisode: true,
      );
    }

    final current = episodeInEffect(episodes);
    final start = parseServerDate(current?.episodeFrom);
    final end = parseServerDate(current?.episodeTo);
    if (start == null) return FrequencyCalendarSetup(clinicianCode: clinician);

    final lupaLoad = loadLupaOf(context, patientId, current);
    final visits = await _loadVisits(context, patientId, start,
        end ?? DateTime(start.year, start.month, start.day + 59));
    return FrequencyCalendarSetup(
      episodeStart: start,
      episodeEnd: end,
      visits: visits,
      clinicianCode: clinician,
      lupa: await lupaLoad,
    );
  } catch (e) {
    debugPrint('loadFrequencyCalendarSetup error: $e');
    return FrequencyCalendarSetup.none;
  }
}

/// The patient's visits from [from] to [to], every discipline.
Future<List<PatientDayVisit>> _loadVisits(
    BuildContext context, int patientId, DateTime from, DateTime to) async {
  final rows = await getPatientCalendarVisits(
    context: context,
    patientId: patientId,
    dateFrom: ClinicTime.ymd(from),
    dateTo: ClinicTime.ymd(to),
  );
  final visits = <PatientDayVisit>[];
  for (final v in rows ?? const []) {
    final from = ClinicTime.parse(v.visiteDateTimeFrom);
    final code = (v.discipline ?? '').trim();
    if (from == null || code.isEmpty) continue;
    rememberDisciplineColor(code, v.disciplineColor);
    final missed = v.isVisitMissed == true;
    final completed = v.isVisitCompleted == true;
    // The patient calendar names each visit after its clinician.
    final clinician = (v.patientName ?? '').trim();
    visits.add(PatientDayVisit(
      dayOnly(from),
      frequencyDiscipline(code),
      code: code,
      label: scheduleVisitLabel(code, v.visitTypeName,
          missed ? 'missed' : (completed ? 'completed' : '')),
      clinician: clinician,
      start: from,
      completed: completed,
      missed: missed,
    ));
  }
  return visits;
}
