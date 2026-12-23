import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

import 'frequency_calendar_plan.dart';
import 'new_discipline/new_discipline_data.dart';
import 'plan_of_care_disciplines.dart';

/// A visit's colour: its clinician's discipline (PTA pink, OT orange ...),
/// darker when too light to read on a pale day.
Color frequencyVisitColor(PatientDayVisit v) {
  final code = v.code.trim().toUpperCase();
  final color = scheduleDisciplineColors[code] ??
      (code.isEmpty ? frequencyDisciplineColor(v.discipline) : disciplineColor(code));
  return readableOnPale(color);
}

String _labelOf(PatientDayVisit v) => v.label.isEmpty ? v.discipline : v.label;

/// "Completed", "Missed" or "Scheduled".
String frequencyVisitStatus(PatientDayVisit v) =>
    v.completed ? 'Completed' : (v.missed ? 'Missed' : 'Scheduled');

/// The patient's visits in a day, as on the Schedule tab and the other
/// calendars: the short label in the discipline's colour ("OT Revisit") and
/// who does it, a tick when completed. As many as fit; when there are more,
/// the last line ends with "+2". The day's hover card
/// ([FrequencyDayVisitsHover]) has the details.
class FrequencyDayVisitLines extends StatelessWidget {
  const FrequencyDayVisitLines(this.visits, {super.key});

  final List<PatientDayVisit> visits;

  static const _lineHeight = 14.0;

  Widget _line(PatientDayVisit v, {int more = 0}) {
    final color = frequencyVisitColor(v);
    return SizedBox(
      height: _lineHeight,
      child: Row(children: [
        Flexible(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: _labelOf(v),
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
              if (v.clinician.isNotEmpty)
                TextSpan(
                  text: ' · ${v.clinician}',
                  style: const TextStyle(color: Color(0xFF555555)),
                ),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FormBuilderTextStyle.normal10style
                .copyWith(fontSize: 10.5, height: 1.2),
          ),
        ),
        if (v.completed) ...[
          const SizedBox(width: 3),
          const Icon(Icons.check, size: 10, color: Color(0xFF27AE60)),
        ],
        if (more > 0) ...[
          const SizedBox(width: 4),
          Text(
            '+$more',
            style: FormBuilderTextStyle.bold10Style
                .copyWith(fontSize: 10.5, color: const Color(0xFF0089B3)),
          ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (visits.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final room = ((box.maxHeight - 2) / _lineHeight).floor();
      if (room <= 0) return const SizedBox.shrink();
      final shown = visits.length <= room ? visits.length : room;
      final hidden = visits.length - shown;
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < shown; i++)
              _line(visits[i], more: i == shown - 1 ? hidden : 0),
          ],
        ),
      );
    });
  }
}

/// Hovering a day (a long press on touch screens) shows a card with each of
/// its visits in full: the label in the discipline's colour, who does it, the
/// time and whether it is scheduled, completed or missed.
class FrequencyDayVisitsHover extends StatelessWidget {
  const FrequencyDayVisitsHover({
    super.key,
    required this.day,
    required this.visits,
    required this.child,
  });

  final DateTime day;
  final List<PatientDayVisit> visits;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (visits.isEmpty) return child;
    const grey = Color(0xFF666666);
    final n = visits.length;
    // Opens just below the day (above it near the bottom of the screen), so
    // the day itself stays in view.
    return LayoutBuilder(builder: (context, box) => Tooltip(
      waitDuration: const Duration(milliseconds: 300),
      preferBelow: true,
      verticalOffset:
          box.maxHeight.isFinite ? box.maxHeight / 2 + 4 : 24,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      richMessage: TextSpan(
        style: FormBuilderTextStyle.normal10style
            .copyWith(fontSize: 12, color: grey, height: 1.45),
        children: [
          TextSpan(
            text: '${DateFormat('EEE, MM/dd/yyyy').format(day)} · '
                '$n visit${n == 1 ? '' : 's'}',
            style: const TextStyle(
                color: Color(0xFF222222), fontWeight: FontWeight.w700),
          ),
          for (final v in visits) ...[
            const TextSpan(text: '\n'),
            TextSpan(
              text: _labelOf(v),
              style: TextStyle(
                  color: frequencyVisitColor(v), fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: [
                '',
                if (v.clinician.isNotEmpty) v.clinician,
                if (v.start != null) DateFormat('h:mm a').format(v.start!),
                frequencyVisitStatus(v),
              ].join('  ·  '),
            ),
          ],
        ],
      ),
      child: child,
    ));
  }
}
