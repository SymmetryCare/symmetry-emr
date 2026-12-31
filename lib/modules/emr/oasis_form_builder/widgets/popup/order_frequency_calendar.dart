// Physician Order → Edit Frequencies opens the frequency calendar (task list
// 1.9), the one Manage Frequency uses, with the patient's open visits plotted.
// The days the Clinical Manager changes go in the order's detail; the visits
// change to match when the order is submitted.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10032008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

import 'frequency_calendar_popup.dart';
import 'frequency_calendar_plan.dart';
import 'frequency_calendar_setup.dart';
import 'frequency_text.dart';
import 'order_frequency_plan.dart';
import 'plan_of_care_disciplines.dart';

final _wire = DateFormat('MM-dd-yyyy');

/// Opens the frequency calendar for the order's patient. [detail]: the
/// order's detail, whose plan (if any) is shown instead of the visits.
/// Returns null on dismissal or if setup failed, the new detail on Save, or
/// an empty string on Save when there are no changes to the order detail.
Future<String?> openOrderFrequencyCalendar(BuildContext context,
    {required int patientFormId,
    String detail = '',
    Future<FrequencyCalendarSetup> Function(BuildContext, int) loadSetup =
        loadFrequencyCalendarSetup}) async {
  final setup = await loadSetup(context, patientFormId);
  if (!context.mounted || identical(setup, FrequencyCalendarSetup.none)) {
    return null;
  }
  final before = currentFrequencyPlan(setup.visits, ClinicTime.today());
  final saved = parseOrderFrequencyDetail(detail);
  final shown = {...before, ...saved};
  if (shown.isEmpty) {
    final own = frequencyDiscipline(setup.clinicianCode);
    if (orderFrequencyDisciplines.contains(own)) shown[own] = [];
    for (final discipline in orderFrequencyDisciplines) {
      shown.putIfAbsent(discipline, () => []);
    }
  }

  final question = QuestionWrapper(
      question: QuestionDataModel.fromJson({
    'question_type_id': 470773008,
    'type': 'STATIC',
    'question_type': 'COMPREHENSIVE',
    'title': 'Frequency/Duration',
    'questions': [
      for (final (i, e) in shown.entries.indexed)
        {
          'question_id': i + 1,
          'type': 'STATIC',
          'title': '',
          'options': [
            {
              'index': 0,
              'label': e.key,
              'value': e.value.map(_wire.format).join(','),
              'selected': e.value.isNotEmpty,
            },
            {'index': 1, 'label': '', 'value': '', 'selected': false},
          ],
        }
    ],
  }));
  final didSave = await showDialog<bool>(
    context: context,
    builder: (_) => FormPatientScope(
      patientFormId: patientFormId,
      child: CalenderPopup(
        templeteName: 'Physician Order',
        questionWrapper: question,
        discipline: shown.keys.first,
        patientFormId: patientFormId,
        loadSetup: (_, __) async => setup,
        replacesOpenVisits: true,
      ),
    ),
  );
  if (didSave != true) return null;
  final after = {
    for (final g in frequencyGroups(question.subQuestionWrappers))
      g.discipline: g.visits,
  };
  if (orderFrequencyDetail(after, shown).isEmpty) return '';
  // Changes against the visits. Back to the visits as they are: an earlier
  // plan in the detail no longer holds.
  final changed = orderFrequencyDetail(after, before);
  return changed.isEmpty && saved.isNotEmpty
      ? 'Reviewed on the frequency calendar'
      : changed;
}
