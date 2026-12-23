import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

import 'frequency_calendar_plan.dart';
import 'frequency_text.dart';
import 'new_discipline/new_discipline_data.dart';

/// Manage Frequency's view of the form's patient: the episode in effect (else
/// the latest), the patient's visits in it, and the form clinician's
/// discipline. [FrequencyCalendarSetup.none] when the form can't be loaded;
/// without an episode, no visits.
Future<FrequencyCalendarSetup> loadFrequencyCalendarSetup(
    BuildContext context, int patientFormId) async {
  try {
    final form =
        await getPatientFormByPatientID(context, patientFormId: patientFormId);
    final patientId = form.patientId;
    if (patientId <= 0 || !context.mounted) return FrequencyCalendarSetup.none;
    final clinician = form.assignedTo.clinician.abbreviation.trim();

    final episodes = await getEpisodeChartDropdown(context, patientId);
    EpisodeChartDropdownData? current;
    for (final e in episodes) {
      if (e.isCurrent) current = e;
    }
    current ??= episodes.isEmpty ? null : episodes.last;
    final start = parseServerDate(current?.episodeFrom);
    final end = parseServerDate(current?.episodeTo);
    if (start == null || !context.mounted) {
      return FrequencyCalendarSetup(clinicianCode: clinician);
    }

    final rows = await getPatientCalendarVisits(
      context: context,
      patientId: patientId,
      dateFrom: ClinicTime.ymd(start),
      dateTo: ClinicTime.ymd(end ?? start.add(const Duration(days: 59))),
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
    return FrequencyCalendarSetup(
      episodeStart: start,
      episodeEnd: end,
      visits: visits,
      clinicianCode: clinician,
    );
  } catch (e) {
    debugPrint('loadFrequencyCalendarSetup error: $e');
    return FrequencyCalendarSetup.none;
  }
}
