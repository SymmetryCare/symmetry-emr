import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import '../recert_window.dart';

// Rescheduling a visit from the patient's calendar (Upcoming Reassessments /
// Supervisory Visits → calendar icon): the rules for what may move where, and
// the dialog that confirms a move (picked by tap, or by drag & drop).

/// A reschedule reason the clinician may pick (optional).
typedef VisitMoveReason = ({int id, String label});

/// The reasons offered: the caller's loader, e.g. the server's
/// `/reschedule-reason` list; none by default.
typedef VisitMoveReasonLoader = Future<List<VisitMoveReason>> Function(
    BuildContext context);

Future<List<VisitMoveReason>> noVisitMoveReasons(BuildContext _) async =>
    const [];

final _date = DateFormat('MM/dd/yyyy');
final _day = DateFormat('EEE, MM/dd/yyyy');
final _time = DateFormat('h:mm a');

DateTime? visitStart(ClinicianCalendarVisitData v) =>
    ClinicTime.parse(v.visiteDateTimeFrom);

/// The visit's length: its end less its start; an hour when the end is
/// missing, at least 15 minutes.
Duration visitLength(ClinicianCalendarVisitData v) {
  final start = visitStart(v);
  final end = ClinicTime.parse(v.visitDateTimeTo);
  if (start == null || end == null || !end.isAfter(start)) {
    return const Duration(hours: 1);
  }
  final length = end.difference(start);
  return length < const Duration(minutes: 15)
      ? const Duration(minutes: 15)
      : length;
}

/// Whether a visit can be moved: one still to be done (not completed,
/// missed or in progress), with a start on record.
bool canMoveVisit(ClinicianCalendarVisitData v) =>
    (v.visitId ?? 0) > 0 &&
    v.canMove != false &&
    v.isVisitCompleted != true &&
    v.isVisitMissed != true &&
    v.onWay != true &&
    visitStart(v) != null;

/// The visit's start moved to [day], keeping its time of day.
DateTime sameTimeOn(ClinicianCalendarVisitData v, DateTime day) {
  final start = visitStart(v) ?? DateTime(day.year, day.month, day.day, 9);
  return DateTime(day.year, day.month, day.day, start.hour, start.minute);
}

/// What stops the visit moving to [start]–[end], or null when it can:
/// the end before the start, a time already past, nothing changed, or the
/// same clinician seeing the patient twice that day (the server allows one).
String? moveProblem({
  required ClinicianCalendarVisitData visit,
  required DateTime start,
  required DateTime end,
  required Iterable<ClinicianCalendarVisitData> others,
  required DateTime now,
}) {
  if (!end.isAfter(start)) return 'The end time must be after the start time.';
  final from = visitStart(visit);
  if (from != null &&
      from == start &&
      from.add(visitLength(visit)) == end) {
    return 'Pick a new date or time.';
  }
  if (start.isBefore(now)) return 'Pick a time later than now.';
  final clinician = (visit.patientName ?? '').trim();
  if (clinician.isNotEmpty) {
    for (final o in others) {
      if (o.visitId == visit.visitId || o.isVisitMissed == true) continue;
      final s = visitStart(o);
      if (s != null &&
          DateUtils.isSameDay(s, start) &&
          (o.patientName ?? '').trim() == clinician) {
        return '$clinician already has a visit with this patient on '
            '${_date.format(start)}.';
      }
    }
  }
  return null;
}

/// Whether [start] falls on or before the due date (false: after it).
bool onOrBeforeDue(DateTime start, DateTime due) =>
    !DateTime(start.year, start.month, start.day)
        .isAfter(DateTime(due.year, due.month, due.day));

/// Confirms (and saves) a visit's new date and time. Opened with the visit's
/// own time (tap) or the drop target's (drag & drop); pops true once saved.
class PatientVisitMoveDialog extends StatefulWidget {
  const PatientVisitMoveDialog({
    super.key,
    required this.visit,
    required this.start,
    required this.others,
    this.dueDate,
    this.dueLabel = '',
    required this.save,
    this.loadReasons = noVisitMoveReasons,
    this.dragged = false,
    this.recert,
    this.onSaved,
  });

  final ClinicianCalendarVisitData visit;

  /// The proposed start; the end keeps the visit's length.
  final DateTime start;

  /// The patient's other visits (one visit per clinician a day).
  final List<ClinicianCalendarVisitData> others;

  /// The follow-up's due date, shown under the new time; null (the
  /// clinician's Calendar) shows none.
  final DateTime? dueDate;

  /// "Reassessment Due" / "Supervisory Due".
  final String dueLabel;

  /// Saves the move; returns an error to show, or null once saved.
  final Future<String?> Function(DateTime start, DateTime end, int? reasonId)
      save;

  /// The reschedule reasons offered (optional to pick).
  final VisitMoveReasonLoader loadReasons;

  /// Opened by a drag & drop: it asks "Move this visit?" with the old and
  /// new time, and saves with "Yes, Move".
  final bool dragged;

  /// Opened from the recert prompt's Review Schedule: the note says whether
  /// the new day is in the recert window, and a move there asks "Mark As
  /// Recert?" (it becomes the recert visit).
  final RecertMoveTarget? recert;

  /// Called with the saved start, just before the dialog pops true.
  final ValueChanged<DateTime>? onSaved;

  @override
  State<PatientVisitMoveDialog> createState() => _PatientVisitMoveDialogState();
}

class _PatientVisitMoveDialogState extends State<PatientVisitMoveDialog> {
  late DateTime _start = widget.start;
  late DateTime _end = widget.start.add(visitLength(widget.visit));
  late final Future<List<VisitMoveReason>> _reasons =
      widget.loadReasons(context);
  int? _reasonId;
  bool _saving = false;
  String? _error;

  Future<void> _pickDate() async {
    final today = ClinicTime.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start.isBefore(today) ? today : _start,
      firstDate: today,
      lastDate: DateTime(today.year + 2),
    );
    if (picked == null) return;
    final length = _end.difference(_start);
    setState(() {
      _start = DateTime(
          picked.year, picked.month, picked.day, _start.hour, _start.minute);
      _end = _start.add(length);
      _error = null;
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;
    setState(() {
      _error = null;
      if (start) {
        // A new start keeps the visit's length.
        final length = _end.difference(_start);
        _start = DateTime(_start.year, _start.month, _start.day, picked.hour,
            picked.minute);
        _end = _start.add(length);
      } else {
        _end = DateTime(
            _start.year, _start.month, _start.day, picked.hour, picked.minute);
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.save(_start, _end, _reasonId);
    if (!mounted) return;
    if (error == null) {
      widget.onSaved?.call(_start);
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    final from = visitStart(v);
    final problem = moveProblem(
      visit: v,
      start: _start,
      end: _end,
      others: widget.others,
      now: ClinicTime.now(),
    );
    final dueDate = widget.dueDate;
    final beforeDue = dueDate == null || onOrBeforeDue(_start, dueDate);
    final due = widget.dueLabel.toLowerCase();
    final name = v.patientName ?? '';
    final recert = widget.recert;
    final toRecert = recert != null && recert.converts(v, _start);
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: const Color(0xFF0089B3),
                child: SizedBox(
                  height: 42,
                  child: Row(children: [
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                          toRecert ? 'Move Visit for Recert' : 'Reschedule Visit',
                          style: emrT(14, FontWeight.w600, Colors.white)),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 21),
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.dragged && from != null) ...[
                      _confirmQuestion(name, v.discipline, from, toRecert),
                      const SizedBox(height: 14),
                    ],
                    Row(children: [
                      EmrAvatar(url: v.patientImgUrl, name: name, radius: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Flexible(
                                child: Text(name,
                                    overflow: TextOverflow.ellipsis,
                                    style: emrT(14, FontWeight.w700)),
                              ),
                              if ((v.discipline ?? '').isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: emrDisciplineColor(v.disciplineColor),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(v.discipline!,
                                      style: emrT(
                                          10, FontWeight.w700, Colors.white)),
                                ),
                              ],
                            ]),
                            Text(
                              [
                                if ((v.visitTypeName ?? '').isNotEmpty)
                                  v.visitTypeName!,
                                if (from != null)
                                  'Now: ${_day.format(from)} · '
                                      '${_time.format(from)}',
                              ].join(' · '),
                              style: emrT(12, FontWeight.w500, EmrC.ink3),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      _field('Date', _day.format(_start),
                          Icons.calendar_today_outlined, _pickDate),
                      _field('Start', _time.format(_start), Icons.schedule,
                          () => _pickTime(start: true)),
                      _field('End', _time.format(_end), Icons.schedule,
                          () => _pickTime(start: false)),
                    ]),
                    const SizedBox(height: 12),
                    FutureBuilder<List<VisitMoveReason>>(
                      future: _reasons,
                      builder: (_, snap) {
                        final reasons = snap.data ?? const [];
                        if (reasons.isEmpty) return const SizedBox.shrink();
                        return DropdownButtonFormField<int>(
                          initialValue: _reasonId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Reason (optional)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final r in reasons)
                              DropdownMenuItem(
                                value: r.id,
                                child: Text(r.label,
                                    overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: _saving
                              ? null
                              : (id) => setState(() => _reasonId = id),
                        );
                      },
                    ),
                    if (recert != null) ...[
                      const SizedBox(height: 12),
                      _recertNote(recert, toRecert),
                    ] else if (dueDate != null) ...[
                    const SizedBox(height: 12),
                    _note(
                      beforeDue
                          ? 'On or before the $due date '
                              '(${_date.format(dueDate)}).'
                          : 'After the $due date '
                              '(${_date.format(dueDate)}).',
                      beforeDue ? EmrC.completed : EmrC.onTheWay,
                      beforeDue
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_rounded,
                    ),
                    ],
                    if ((_error ?? problem) case final message?) ...[
                      const SizedBox(height: 8),
                      _note(message, EmrC.missed, Icons.error_outline),
                    ],
                    const SizedBox(height: 18),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: EmrC.ink2,
                          side: const BorderSide(color: EmrC.cardBorder),
                        ),
                        onPressed:
                            _saving ? null : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0089B3)),
                        onPressed: _saving || problem != null ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(toRecert
                                ? 'Yes, Mark As Recert'
                                : widget.dragged
                                    ? 'Yes, Move'
                                    : 'Save'),
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Move this visit?" and "Ryan Mendoza (RN) · Fri 12/11 9:00 AM →
  /// Thu 12/05 9:00 AM" (the new time follows the fields below).
  Widget _confirmQuestion(
      String name, String? discipline, DateTime from, bool toRecert) {
    final who = [
      if (name.isNotEmpty) name,
      if ((discipline ?? '').isNotEmpty) '($discipline)',
    ].join(' ');
    String when(DateTime d) =>
        '${DateFormat('EEE MM/dd').format(d)} ${_time.format(d)}';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: EmrC.brand.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: EmrC.brand.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              toRecert
                  ? 'Move this visit and mark Recert?'
                  : 'Move this visit?',
              style: emrT(15, FontWeight.w700)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(children: [
              TextSpan(text: '${who.isEmpty ? 'Visit' : who} · ${when(from)} → '),
              TextSpan(
                text: when(_start),
                style: emrT(12.5, FontWeight.w800, EmrC.brand),
              ),
            ]),
            style: emrT(12.5, FontWeight.w500, EmrC.ink2),
          ),
        ],
      ),
    );
  }

  /// In the window: this visit becomes the recert visit and Recert is saved
  /// on Yes. Not in it: Recert stays unsaved.
  Widget _recertNote(RecertMoveTarget recert, bool toRecert) {
    final window = '${_date.format(recert.window.from)} - '
        '${_date.format(recert.window.to)}';
    if (toRecert) {
      return _note(
        'In the recert window ($window). This visit becomes the recert '
        'visit: on Yes it is moved, Recert is saved and the calendar closes.',
        EmrC.completed,
        Icons.check_circle_outline,
      );
    }
    return _note(
      recert.contains(_start)
          ? 'Only a ${recert.discipline.isEmpty ? 'visit' : '${recert.discipline} visit'} '
              'in the recert window can be the recert visit. Recert stays '
              'unsaved.'
          : 'Not in the recert window ($window). The visit is moved, but '
              'Recert stays unsaved until a visit is in the window.',
      EmrC.onTheWay,
      Icons.warning_amber_rounded,
    );
  }

  Widget _field(String label, String value, IconData icon, VoidCallback onTap) =>
      InkWell(
        onTap: _saving ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 150,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: EmrC.cardBorder),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Icon(icon, size: 16, color: EmrC.brand),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: emrT(10.5, FontWeight.w500, EmrC.ink3)),
                  Text(value,
                      overflow: TextOverflow.ellipsis,
                      style: emrT(12.5, FontWeight.w700)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _note(String text, Color color, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text, style: emrT(12, FontWeight.w600, color))),
        ]),
      );
}
