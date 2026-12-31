import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

import 'frequency_text.dart';
import 'new_discipline/new_discipline_data.dart';

/// The Plan of Care's rows that are on Jackie's discipline list, plus any row
/// already filled in on this form. Only hides rows: what is saved keeps every
/// row the server sent. If none matches, all are shown.
List<SubQuestionWrapper> planOfCareRows(List<SubQuestionWrapper> rows) {
  final shown = [
    for (final r in rows)
      if (r.subQuestion.options.isEmpty ||
          isPlanOfCareDiscipline(r.subQuestion.options.first.label) ||
          r.subQuestion.options
              .any((o) => o.selected || o.value.trim().isNotEmpty))
        r,
  ];
  return shown.isEmpty ? rows : shown;
}

/// A Plan of Care discipline's colour (SN, PT, HHA...), as on the patient's
/// Schedule tab; SN has the RN's.
Color frequencyDisciplineColor(String discipline) =>
    scheduleDisciplineColors[discipline] ??
    disciplineColor(frequencySupervisor(discipline) ?? discipline);

/// [color] for text on a pale background: darker when it is too light to
/// read (the RN's lime green).
Color readableOnPale(Color color) => color.computeLuminance() > 0.45
    ? Color.lerp(color, Colors.black, 0.45)!
    : color;

/// One discipline of Manage Frequency: the supervisor's and the assistant's
/// rows (RN + LVN, PT + PTA, OT + COTA) with the one frequency they share.
///
/// The answer keeps its rows as the server sent them. Shared visits are saved
/// on the supervisor's row; a form saved with visits on both shows them
/// together, and they move to the supervisor's row on the next change.
class FrequencyGroup {
  FrequencyGroup(this.discipline, this.rows);

  /// SN, PT, OT... as written in front of the frequency.
  final String discipline;

  /// The supervisor's row first.
  final List<SubQuestionWrapper> rows;

  static final _day = DateFormat('MM-dd-yyyy');

  static String _dates(SubQuestionWrapper r) =>
      r.subQuestion.options.first.value.trim();

  /// Notifies when any of its rows changes.
  late final Listenable changes = Listenable.merge(rows);

  /// The picked days of all its rows, in date order.
  List<DateTime> get visits => {
        for (final r in rows)
          for (final d in _dates(r).split(','))
            if (d.trim().isNotEmpty) _day.parse(d.trim()),
      }.toList()
        ..sort();

  set visits(List<DateTime> days) {
    final sorted = days.toSet().toList()..sort();
    rows.first.updateTextFieldValue(0, sorted.map(_day.format).join(','));
    for (final r in rows.skip(1)) {
      if (_dates(r).isNotEmpty || r.subQuestion.options.first.selected) {
        r.updateTextFieldValue(0, '');
      }
    }
    if (sorted.isEmpty && !selected) requestFollow = false;
  }

  /// "Request LVN to follow" (7.4.5), kept on the supervisor's row as its
  /// second option, where the evaluation forms first had it.
  bool get requestFollow {
    final options = rows.first.subQuestion.options;
    return options.length > 1 && options[1].selected;
  }

  set requestFollow(bool on) {
    final options = rows.first.subQuestion.options;
    if (options.length < 2 || options[1].selected == on) return;
    if (!on) _clearFollowAssistant();
    rows.first.setOptionSelected(1, on);
  }

  /// The assistant the clinician asks for by name (task list 1.6), kept as
  /// the supervisor row's third option: label = name, value = employeeId.
  /// Null: any assistant.
  int? get followAssistantId {
    final options = rows.first.subQuestion.options;
    if (options.length < 3 || !options[2].selected) return null;
    return int.tryParse(options[2].value.trim());
  }

  void setFollowAssistant(int? employeeId, {String name = ''}) {
    final options = rows.first.subQuestion.options;
    if (employeeId == null) {
      if (_clearFollowAssistant()) rows.first.forceNotify();
      return;
    }
    if (options.length < 2) return;
    if (options.length < 3) {
      options.add(StaticOptionModel(
        index: 2,
        label: name,
        value: '$employeeId',
        selected: true,
        questionAnswerType: AnswerType.textBox,
      ));
    } else {
      options[2]
        ..label = name
        ..value = '$employeeId'
        ..selected = true;
    }
    rows.first.forceNotify();
  }

  /// Unnames the assistant; true when one was named.
  bool _clearFollowAssistant() {
    final options = rows.first.subQuestion.options;
    if (options.length < 3 || !options[2].selected) return false;
    options[2]
      ..label = ''
      ..value = ''
      ..selected = false;
    return true;
  }

  void toggleVisit(DateTime day) {
    final days = visits;
    if (!days.remove(day)) days.add(day);
    visits = days;
  }

  bool get selected => rows.any((r) => r.subQuestion.options.first.selected);

  /// The checkbox: unticks every ticked row, or ticks those with visits (the
  /// supervisor's when there are none).
  void toggleSelected() {
    final ticked =
        rows.where((r) => r.subQuestion.options.first.selected).toList();
    final filled = rows.where((r) => _dates(r).isNotEmpty).toList();
    final change = ticked.isNotEmpty
        ? ticked
        : filled.isNotEmpty
            ? filled
            : [rows.first];
    for (final r in change) {
      r.toggleOption(0);
    }
    if (!selected) requestFollow = false;
  }

  /// Its colour on the patient's Schedule tab; SN has the RN's.
  Color get color => frequencyDisciplineColor(discipline);

  /// [color] for text on a pale day: darker when it is too light to read (the
  /// RN's lime green).
  Color get textColor => readableOnPale(color);

  /// "SN 2W4, 1W4", '' with no visits.
  String get frequency =>
      frequencyWithDiscipline(discipline, frequencySummary(visits));

  /// "RN" on the visits of a frequency an assistant shares that stay the
  /// supervisor's: the last and, past day 30 of the episode, the 30-day one
  /// ([supervisorVisitDays]). '' for the others.
  String supervisorOn(DateTime day,
      {DateTime? episodeStart, List<DateTime>? picked}) {
    if (!supervisorVisitDays(picked ?? visits, episodeStart: episodeStart)
        .contains(day)) {
      return '';
    }
    return frequencySupervisor(discipline) ?? '';
  }
}

/// The rows of [planOfCareRows] as one [FrequencyGroup] per discipline, in
/// the Plan of Care's order; a discipline not on the list comes last.
List<FrequencyGroup> frequencyGroups(List<SubQuestionWrapper> rows) {
  String code(SubQuestionWrapper r) => r.subQuestion.options.first.label;
  final byDiscipline = <String, List<SubQuestionWrapper>>{
    for (final d in planOfCareStaff.keys) d: [],
  };
  for (final r in planOfCareRows(rows)) {
    if (r.subQuestion.options.isEmpty) continue;
    byDiscipline.putIfAbsent(frequencyDiscipline(code(r)), () => []).add(r);
  }
  int rank(String discipline, SubQuestionWrapper r) =>
      planOfCareStaff[discipline]?.indexWhere(
          (s) => code(r).toUpperCase().contains(RegExp('\\b$s\\b'))) ??
      0;
  return [
    for (final MapEntry(key: d, value: list) in byDiscipline.entries)
      if (list.isNotEmpty)
        FrequencyGroup(
            d, list..sort((a, b) => rank(d, a).compareTo(rank(d, b)))),
  ];
}
