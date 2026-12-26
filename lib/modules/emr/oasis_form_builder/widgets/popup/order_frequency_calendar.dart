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
import 'frequency_calendar_setup.dart';
import 'order_frequency_plan.dart';
import 'plan_of_care_disciplines.dart';

final _wire = DateFormat('MM-dd-yyyy');

/// Opens the frequency calendar for the order's patient. [detail]: the
/// order's detail, whose plan (if any) is shown instead of the visits.
/// Returns null when the patient can't be found, else the new detail ('':
/// nothing changed, the detail stays). A patient with no visit to plan opens the patient
/// calendar, as before.
Future<String?> openOrderFrequencyCalendar(BuildContext context,
    {required int patientFormId, String detail = ''}) async {
  final setup = await loadFrequencyCalendarSetup(context, patientFormId);
  if (!context.mounted) return null;
  final before = currentFrequencyPlan(setup.visits, ClinicTime.today());
  final saved = parseOrderFrequencyDetail(detail);
  final shown = {...before, ...saved};
  if (shown.isEmpty) {
    final opened = await openFrequencyCalendar(context,
        patientFormId: patientFormId, detail: detail);
    return opened ? '' : null;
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
  await showDialog<void>(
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
  final after = {
    for (final g in frequencyGroups(question.subQuestionWrappers))
      g.discipline: g.visits,
  };
  // Changes against the visits. Back to the visits as they are: an earlier
  // plan in the detail no longer holds.
  final changed = orderFrequencyDetail(after, before);
  return changed.isEmpty && saved.isNotEmpty
      ? 'Reviewed on the frequency calendar'
      : changed;
}
