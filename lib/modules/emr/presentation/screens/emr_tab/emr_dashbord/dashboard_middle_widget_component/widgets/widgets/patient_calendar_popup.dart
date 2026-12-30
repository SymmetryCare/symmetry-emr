import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/waiting_for_signature.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_month_list_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_visit_calendar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_rules.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_warning.dart';

import '../recert_window.dart';
import 'patient_visit_move.dart';

/// The patient's own calendar, opened from Upcoming Reassessments' "Open
/// Calendar". It shows every visit planned for the patient (all clinicians,
/// each with its discipline) so a therapist can see who is scheduled closest
/// to the reassessment due date and swap visits with the assistant if needed.
///
/// Day / Week are the Calendar tab's own calendar ([EmrVisitCalendar]); Month
/// is drawn like the Calendar tab's month grid and day list.
///
/// Visits come from [PatientCalendarPopup.loadVisits]
/// (`GET /patient-visits/calendar-by-patient`), a month at a time as the
/// calendar moves; each is named after its clinician (name,
/// photo, role) with the discipline badge (RN, PT, OT ...).
///
/// With [moveVisit] the schedule can be rearranged to meet the due date: a
/// visit still to be done is dragged to another day (Month) or day and time
/// (Day / Week), or clicked to pick a new date and time; either way
/// [PatientVisitMoveDialog] confirms it before it is saved.
///
/// With [recert] (Review Schedule in the recert prompt) the recert window's
/// days are highlighted and a note says to move a visit into it; moving one
/// there asks "Mark As Recert?" and on Yes the calendar closes (popping true)
/// so the opener saves Recert.
class PatientCalendarPopup extends StatefulWidget {
  const PatientCalendarPopup({
    super.key,
    required this.patientId,
    required this.patientName,
    this.mrn = '',
    this.imgUrl = '',
    this.dueDate,
    this.dueLabel = 'Reassessment Due',
    this.showDueTiles = true,
    required this.loadVisits,
    this.moveVisit,
    this.onVisitMoved,
    this.loadReasons,
    this.assignToMe,
    this.recert,
    this.loadLupa,
  });

  final int patientId;
  final String patientName;
  final String mrn;
  final String imgUrl;

  /// The reassessment due date, highlighted on the calendar (today when
  /// none is known).
  final DateTime? dueDate;

  /// What the due date is for: "Reassessment Due" / "Supervisory Due".
  final String dueLabel;

  /// Whether the bar shows the due date and the Closest Scheduled Visit.
  /// False for a Physician Order's Edit Frequencies (Dec 18 doc, 7.3.6):
  /// there is nothing due, the due date only picks the day it opens on.
  final bool showDueTiles;

  /// Saves a visit's new start / end (and optional reason id); returns an
  /// error to show, or null once saved. Null: the calendar is view only.
  final Future<String?> Function(
    BuildContext context,
    ClinicianCalendarVisitData visit,
    DateTime start,
    DateTime end,
    int? reasonId,
  )? moveVisit;

  /// Called after each visit moved (the list behind reloads on close).
  final VoidCallback? onVisitMoved;

  /// "Assign to me" on a visit the server marks canAssignToMe; returns an
  /// error to show, or null once assigned. Null: no such button.
  final Future<String?> Function(
      BuildContext context, ClinicianCalendarVisitData visit)? assignToMe;

  /// The reschedule reasons (default: the server's list).
  final VisitMoveReasonLoader? loadReasons;

  /// Loads the patient's visits from one day to another (both included),
  /// e.g. `getPatientCalendarVisits`; null when the load failed.
  final Future<List<ClinicianCalendarVisitData>?> Function(
      BuildContext context, DateTime from, DateTime to) loadVisits;

  /// The recert window to move a visit into, see the class comment.
  final RecertMoveTarget? recert;

  /// The patient's episode with its LUPA thresholds (task 2.6): while its
  /// visits leave a 30-day period under one, a warning shows; moving a visit
  /// so the count is fine again removes it. Null, or null loaded: no warning.
  final Future<LupaEpisode?> Function(BuildContext context)? loadLupa;

  @override
  State<PatientCalendarPopup> createState() => _PatientCalendarPopupState();
}

const _teal = Color(0xFF0089B3);
const _visitDayBg = Color(0xFFEEF7EE); // Calendar tab: a day with visits
const _windowBg = Color(0xFFFFF3DC); // a recert window day
const _windowLine = Color(0xFFE59A1A);
final _date = DateFormat('MM/dd/yyyy');

class _PatientCalendarPopupState extends State<PatientCalendarPopup> {
  late final DateTime _today = ClinicTime.today();
  late final DateTime _due = _dayOnly(widget.dueDate ?? _today);

  /// 'Day', 'Week' or 'Month'; opens on Month for the overview around the
  /// due date.
  String _view = 'Month';

  /// The day on screen (Day / Week) and the day picked in Month.
  late DateTime _day = _due;

  final _visitsById = <int, ClinicianCalendarVisitData>{};
  List<ClinicianCalendarVisitData> get _visits => _visitsById.values.toList();

  /// Day ranges already loaded (both ends included), and whether a load is
  /// running / failed.
  final _loaded = <({DateTime from, DateTime to})>[];
  int _loading = 0;
  bool _failed = false;

  /// A note after a move, e.g. the server moved it past a holiday.
  String? _notice;

  bool get _canMove => widget.moveVisit != null;

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// The month grid's first and last day for the month [day] is in: the
  /// days before and after it in the first and last week are shown too.
  static ({DateTime from, DateTime to}) _gridOf(DateTime day) {
    final first = DateTime(day.year, day.month);
    final from = DateTime(first.year, first.month, 1 - first.weekday % 7);
    final last = DateTime(day.year, day.month + 1, 0);
    return (from: from, to: DateTime(last.year, last.month, last.day + 6 - last.weekday % 7));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The weeks either side of today and the due date in one request.
      final first = _today.isBefore(_due) ? _today : _due;
      final last = _today.isBefore(_due) ? _due : _today;
      _load(_gridOf(DateTime(first.year, first.month - 1)).from,
          _gridOf(DateTime(last.year, last.month + 1)).to);
      _loadLupa();
    });
  }

  LupaEpisode? _lupa;

  Future<void> _loadLupa() async {
    final lupa = await widget.loadLupa?.call(context);
    if (lupa == null || !mounted) return;
    setState(() => _lupa = lupa);
    // The count needs every visit of the episode.
    if (!_covered(lupa.start, lupa.lastDay(2))) {
      await _load(lupa.start, lupa.lastDay(2));
    }
  }

  bool _covered(DateTime from, DateTime to) =>
      _loaded.any((r) => !r.from.isAfter(from) && !r.to.isBefore(to));

  /// The 30-day periods under their LUPA threshold; none until the whole
  /// episode is loaded.
  List<LupaRisk> get _lupaRisks {
    final lupa = _lupa;
    if (lupa == null || !_covered(_dayOnly(lupa.start), lupa.lastDay(2))) {
      return const [];
    }
    return lupaRisks(
      lupa,
      [
        for (final v in _visits)
          if (_startOf(v) case final s? when v.isVisitMissed != true) s,
      ],
      today: _today,
    );
  }

  /// Loads the month [day] is in, with its grid's days of the months before
  /// and after, unless they are all loaded already.
  void _ensureMonth(DateTime day) {
    final grid = _gridOf(day);
    if (!_covered(grid.from, grid.to)) _load(grid.from, grid.to);
  }

  Future<void> _load(DateTime from, DateTime to) async {
    setState(() {
      _loading++;
      _failed = false;
    });
    final visits = await widget.loadVisits(context, from, to);
    if (!mounted) return;
    setState(() {
      _loading--;
      if (visits == null) {
        _failed = true;
        return;
      }
      for (final v in visits) {
        if (v.visitId case final id? when id > 0) _visitsById[id] = v;
      }
      _loaded.add((from: _dayOnly(from), to: _dayOnly(to)));
    });
  }

  /// Opens [PatientVisitMoveDialog] for [v] at [start] (its own time when
  /// clicked, the drop's when dragged); once saved, reloads what is loaded.
  Future<void> _reschedule(ClinicianCalendarVisitData v, DateTime start,
      {bool dragged = false}) async {
    final move = widget.moveVisit;
    if (move == null) return;
    if (!canMoveVisit(v)) {
      setState(() => _notice = v.canMove == false
          ? 'You can only move your own discipline\'s visits.'
          : v.isVisitCompleted == true
          ? 'A completed visit can\'t be rescheduled.'
          : v.isVisitMissed == true
              ? 'A missed visit can\'t be rescheduled.'
              : 'A visit in progress can\'t be rescheduled.');
      return;
    }
    DateTime? savedStart;
    final saved = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => PatientVisitMoveDialog(
        visit: v,
        start: start,
        others: _visits,
        dueDate: _due,
        dueLabel: widget.dueLabel,
        save: (s, e, reasonId) => move(context, v, s, e, reasonId),
        loadReasons: widget.loadReasons ?? noVisitMoveReasons,
        dragged: dragged,
        recert: widget.recert,
        onSaved: (s) => savedStart = s,
      ),
    );
    if (saved != true || !mounted) return;
    widget.onVisitMoved?.call();
    // Moved into the recert window: the opener saves Recert.
    if (widget.recert case final recert?
        when savedStart != null && recert.converts(v, savedStart!)) {
      Navigator.of(context).pop(true);
      return;
    }
    final id = v.visitId!;
    setState(() {
      _notice = null;
      _visitsById.remove(id);
    });
    await _reloadLoaded();
    if (!mounted) return;
    // The server moves a visit off a company holiday to the next working day.
    final landed = _visitsById[id] == null ? null : _startOf(_visitsById[id]!);
    setState(() {
      _notice = landed != null && !DateUtils.isSameDay(landed, start)
          ? '${_date.format(start)} is a holiday: the visit was moved to '
              '${_date.format(landed)}.'
          : 'Visit rescheduled.';
      _day = landed ?? start;
    });
  }

  /// "Assign to me": asks first, then the visit becomes the signed-in
  /// clinician's and its clinician gets a notification.
  Future<void> _assignToMe(ClinicianCalendarVisitData v) async {
    final assign = widget.assignToMe;
    if (assign == null) return;
    final who = (v.patientName ?? '').trim();
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black26,
      builder: (dialogContext) => AlertDialog(
        title: Text('Assign to me', style: emrT(15, FontWeight.w700)),
        content: Text(
          'This visit becomes yours'
          '${who.isEmpty || who == 'Unassigned' ? '' : ' and $who is notified'}.',
          style: emrT(13, FontWeight.w500, EmrC.ink3),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: EmrC.brand,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Assign'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await assign(context, v);
    if (!mounted) return;
    if (error != null) {
      setState(() => _notice = error);
      return;
    }
    widget.onVisitMoved?.call();
    setState(() {
      _notice = 'Visit assigned to you.'
          '${who.isEmpty || who == 'Unassigned' ? '' : ' $who was notified.'}';
      _visitsById.remove(v.visitId);
    });
    await _reloadLoaded();
  }

  /// Reloads every day already loaded (the moved visit's old and new days).
  Future<void> _reloadLoaded() async {
    if (_loaded.isEmpty) return _retry();
    var from = _loaded.first.from, to = _loaded.first.to;
    for (final r in _loaded) {
      if (r.from.isBefore(from)) from = r.from;
      if (r.to.isAfter(to)) to = r.to;
    }
    _loaded.clear();
    await _load(from, to);
  }

  void _retry() {
    final grid = _gridOf(_day);
    _load(grid.from, grid.to);
  }

  /// "Jackie PTA": the clinician's first name and discipline.
  static String _short(ClinicianCalendarVisitData v) => [
        if (!v.waitingForSignature) (v.patientName ?? '').split(' ').first,
        v.discipline ?? '',
      ].where((s) => s.isNotEmpty).join(' ');

  DateTime? _startOf(ClinicianCalendarVisitData v) =>
      ClinicTime.parse(v.visiteDateTimeFrom);

  List<ClinicianCalendarVisitData> _on(DateTime day) => [
        for (final v in _visits)
          if (_startOf(v) case final s? when DateUtils.isSameDay(s, day)) v
      ]..sort((a, b) =>
          (a.visiteDateTimeFrom ?? '').compareTo(b.visiteDateTimeFrom ?? ''));

  /// The visit (not missed) nearest the due date.
  ClinicianCalendarVisitData? get _closestToDue {
    ClinicianCalendarVisitData? best;
    var bestGap = 1 << 30;
    for (final v in _visits) {
      final s = _startOf(v);
      if (s == null || v.isVisitMissed == true) continue;
      final gap = _dayOnly(s).difference(_due).inDays.abs();
      if (gap < bestGap) {
        best = v;
        bestGap = gap;
      }
    }
    return best;
  }

  void _setView(String view) => setState(() => _view = view);

  void _goTo(DateTime day) {
    setState(() => _day = day);
    _ensureMonth(day);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
      ),
      child: SizedBox(
        width: (size.width * .88).clamp(640, 1240).toDouble(),
        height: (size.height * .9).clamp(460, 860).toDouble(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _patientBar(),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: LupaWarning(_lupaRisks,
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 12)),
            ),
            if (widget.recert case final recert?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: _recertGuide(recert),
              ),
            const Divider(height: 1, color: EmrC.line),
            SizedBox(
              height: 6,
              child: _loading > 0
                  ? const LinearProgressIndicator(minHeight: 2)
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: _view == 'Month'
                    ? _monthView()
                    : EmrVisitCalendar(
                        visits: _visits,
                        view: _view,
                        onView: _setView,
                        day: _day,
                        onDayChanged: _goTo,
                        onOpenVisit: (id) {
                          final v = _visitsById[id];
                          final start = v == null ? null : _startOf(v);
                          if (v != null && start != null) _reschedule(v, start);
                        },
                        onMoveVisit: _canMove
                            ? (v, start) => _reschedule(v, start, dragged: true)
                            : null,
                        canMove: canMoveVisit,
                        // Every visit its own card, even at the same time.
                        sideBySide: true,
                        showRefresh: false,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => ColoredBox(
        color: _teal,
        child: SizedBox(
          height: 42,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Patient Calendar',
                  style: emrT(14, FontWeight.w600, Colors.white),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      );

  Widget _patientBar() {
    final closest = _closestToDue;
    final closestStart = closest == null ? null : _startOf(closest);
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmrAvatar(url: widget.imgUrl, name: widget.patientName, radius: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.patientName.isEmpty ? 'Patient' : widget.patientName,
                  style: emrT(15, FontWeight.w700),
                ),
                if (widget.mrn.isNotEmpty)
                  Text('MRN: ${widget.mrn}',
                      style: emrT(12, FontWeight.w500, EmrC.ink3)),
              ],
            ),
          ],
        ),
        if (widget.showDueTiles) ...[
          if (widget.recert case final recert?)
            _infoTile(
              icon: Icons.date_range_outlined,
              color: _windowLine,
              label: 'Recert Window',
              value: '${_date.format(recert.window.from)} - '
                  '${_date.format(recert.window.to)}',
            )
          else
            _infoTile(
              icon: Icons.flag_outlined,
              color: EmrC.missed,
              label: widget.dueLabel,
              value: _date.format(_due),
            ),
          _infoTile(
            icon: Icons.event_available_outlined,
            color: EmrC.brand,
            label: 'Closest Scheduled Visit',
            value: closest == null || closestStart == null
                ? 'Not Available'
                : '${_date.format(closestStart)} (${_short(closest)})',
          ),
        ],
        if (_canMove && widget.recert == null)
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.pan_tool_alt_outlined, size: 15, color: EmrC.ink3),
            const SizedBox(width: 5),
            Text('Drag a visit to another day or time, or click it to reschedule',
                style: emrT(11.5, FontWeight.w500, EmrC.ink3)),
          ]),
        if (_notice case final notice?)
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 2, 4),
            decoration: BoxDecoration(
              color: EmrC.brand.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.info_outline, size: 15, color: EmrC.brand),
              const SizedBox(width: 6),
              Text(notice, style: emrT(12, FontWeight.w600, EmrC.brand)),
              IconButton(
                tooltip: 'Dismiss',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _notice = null),
                icon: const Icon(Icons.close, size: 14, color: EmrC.brand),
              ),
            ]),
          ),
        if (_failed)
          TextButton.icon(
            onPressed: _retry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Could not load visits. Retry'),
          ),
      ],
    );
  }

  /// What to do in the recert window mode: move one of the clinician's
  /// visits into the highlighted window; it becomes the recert visit.
  Widget _recertGuide(RecertMoveTarget recert) {
    final window = '${_date.format(recert.window.from)} - '
        '${_date.format(recert.window.to)}';
    final visit = recert.discipline.isEmpty
        ? 'a visit'
        : 'one of your ${recert.discipline} visits';
    final suggested = recert.suggested;
    final suggestedStart = suggested == null ? null : _startOf(suggested);
    final steps = <String>[
      'Drag $visit onto a highlighted day in the recert window ($window), '
          'or click the visit and pick a date in the window.',
      if (suggestedStart != null)
        'Closest one to move: your ${suggested!.discipline ?? ''} visit on '
            '${_date.format(suggestedStart)} at '
            '${DateFormat('h:mm a').format(suggestedStart)}.',
      'Confirm the move: that visit becomes the recert visit, Recert is '
          'saved with the skilled need you typed, and this calendar closes.',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _windowBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _windowLine.withValues(alpha: .45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.event_repeat_rounded, size: 18, color: _windowLine),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Move a visit into the recert window to mark Recert',
                    style: emrT(13, FontWeight.w700)),
                const SizedBox(height: 4),
                for (var i = 0; i < steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('${i + 1}. ${steps[i]}',
                        style: emrT(12, FontWeight.w500, EmrC.ink2)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: .25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: emrT(10.5, FontWeight.w500, EmrC.ink2)),
                Text(value, style: emrT(12.5, FontWeight.w700, color)),
              ],
            ),
          ],
        ),
      );

  // ─────────────────────────────── Month ───────────────────────────────

  Widget _monthView() => LayoutBuilder(builder: (context, box) {
        final narrow = box.maxWidth < 1000;
        final controls = Row(mainAxisSize: MainAxisSize.min, children: [
          EmrDateNav(
            label: DateFormat('MMMM yyyy').format(_day),
            onPrev: () => _goTo(DateTime(_day.year, _day.month - 1, 1)),
            onNext: () => _goTo(DateTime(_day.year, _day.month + 1, 1)),
            width: 160,
          ),
          const SizedBox(width: 10),
          EmrTodayButton(onPressed: () => _goTo(_today)),
        ]);
        final switcher = EmrSegmented(
          options: const ['Day', 'Week', 'Month'],
          value: _view,
          onChanged: _setView,
        );
        final legend = Wrap(spacing: 12, runSpacing: 6, children: [
          const EmrStatusLegend(),
          _legendBox(),
        ]);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [controls, const Spacer(), switcher]),
                        const SizedBox(height: 8),
                        legend,
                      ],
                    )
                  : Row(children: [
                      controls,
                      const SizedBox(width: 16),
                      Expanded(
                        child: Align(
                            alignment: Alignment.centerRight, child: legend),
                      ),
                      const SizedBox(width: 12),
                      switcher,
                    ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: _monthGrid()),
                    if (box.maxWidth > 820) ...[
                      const SizedBox(width: 6),
                      Expanded(flex: 2, child: _dayList()),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      });

  Widget _legendBox() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: widget.recert == null ? null : _windowBg,
              border: Border.all(
                  color: widget.recert == null ? EmrC.missed : _windowLine,
                  width: 1.6),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text(widget.recert == null ? _dueWords : 'Recert window',
              style: emrT(12, FontWeight.w500, EmrC.ink2)),
        ],
      );

  /// "Reassessment due" / "Supervisory due".
  String get _dueWords {
    final l = widget.dueLabel;
    return l.isEmpty ? 'Due' : l[0] + l.substring(1).toLowerCase();
  }

  Widget _monthGrid() {
    // Sunday first, as on the Calendar tab.
    final grid = _gridOf(_day);
    final gridStart = grid.from;
    final weeks = (grid.to.difference(grid.from).inDays + 1) ~/ 7;
    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      children: [
        Row(
          children: [
            for (final n in names)
              Expanded(
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  color: Colors.blue.shade50,
                  child: Text(n,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700)),
                ),
              ),
          ],
        ),
        for (var w = 0; w < weeks; w++) ...[
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: _dayCell(DateTime(gridStart.year, gridStart.month,
                        gridStart.day + w * 7 + d)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _dayCell(DateTime day) {
    final isToday = DateUtils.isSameDay(day, _today);
    // The recert window replaces the single due day.
    final isDue = widget.recert == null && DateUtils.isSameDay(day, _due);
    final isSelected = DateUtils.isSameDay(day, _day);
    final visits = _on(day);
    if (!_canMove) return _dayCellBody(day, visits, isToday, isDue, isSelected, false);
    return DragTarget<ClinicianCalendarVisitData>(
      // A visit can go to today or later, not to a day already gone.
      onWillAcceptWithDetails: (d) => !day.isBefore(_today),
      onAcceptWithDetails: (d) =>
          _reschedule(d.data, sameTimeOn(d.data, day), dragged: true),
      builder: (_, hovering, __) =>
          _dayCellBody(day, visits, isToday, isDue, isSelected, hovering.isNotEmpty),
    );
  }

  Widget _dayCellBody(DateTime day, List<ClinicianCalendarVisitData> visits,
      bool isToday, bool isDue, bool isSelected, bool dropHere) {
    // The days of the months before and after, shown with their visits; the
    // number is lighter and a click goes to that month.
    final otherMonth = day.month != _day.month;
    final inWindow = widget.recert?.contains(day) ?? false;
    return Material(
      color: dropHere
          ? EmrC.brand.withValues(alpha: .12)
          : isSelected
          ? EmrC.cardHeader
          : inWindow
              ? _windowBg
              : visits.isNotEmpty
                  ? _visitDayBg
                  : otherMonth
                      ? const Color(0xFFFAFAFA)
                      : Colors.white,
      child: InkWell(
        onTap: () => otherMonth ? _goTo(day) : setState(() => _day = day),
        hoverColor: EmrC.soft,
        child: Container(
          decoration: BoxDecoration(
            border: isSelected || dropHere
                ? Border.all(color: EmrC.brand, width: 2)
                : isDue
                    ? Border.all(color: EmrC.missed, width: 1.6)
                    : inWindow
                        ? Border.all(color: _windowLine, width: 1.2)
                        : Border.all(color: const Color(0xFFE0E0E0), width: 0.5),
          ),
          padding: const EdgeInsets.all(6),
          child: LayoutBuilder(builder: (context, c) {
            // Day row 22 + gap 4; a visit row 22 (with the clinician's
            // photo); the "+N more" line 16.
            const rowHeight = 22.0, moreHeight = 16.0;
            final space = c.maxHeight - 26;
            final fitsAll = visits.length * rowHeight <= space;
            final shown = fitsAll
                ? visits.length
                : ((space - moreHeight) / rowHeight)
                    .floor()
                    .clamp(0, visits.length);
            // Too short even for "+N more": the count goes by the day number.
            final moreLine = !fitsAll && space >= moreHeight;
            final hidden = visits.length - shown;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const SizedBox(width: 5),
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: isToday
                        ? const BoxDecoration(
                            color: EmrC.brand, shape: BoxShape.circle)
                        : null,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                        color: isToday
                            ? Colors.white
                            : otherMonth
                                ? Colors.black38
                                : Colors.grey.shade700,
                      ),
                    ),
                  ),
                  if (hidden > 0 && !moreLine) ...[
                    const SizedBox(width: 4),
                    Text('+$hidden',
                        style: emrT(10.5, FontWeight.w700, EmrC.brand)),
                  ],
                  if (isDue)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: EmrC.missed.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('Due',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: emrT(10, FontWeight.w700, EmrC.missed)),
                        ),
                      ),
                    ),
                ]),
                if (shown > 0 || moreLine) const SizedBox(height: 4),
                for (final v in visits.take(shown)) _cellVisit(v),
                if (hidden > 0 && moreLine)
                  SizedBox(
                    height: moreHeight,
                    child: Text('+$hidden more',
                        style: emrT(10.5, FontWeight.w700, EmrC.brand)),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  /// One visit in a month cell: the clinician's photo and name, discipline
  /// badge, time and status dot.
  Widget _cellVisit(ClinicianCalendarVisitData v) {
    final start = _startOf(v)!;
    final look = emrStatusLook(emrVisitStatus(
        completed: v.isVisitCompleted == true,
        missed: v.isVisitMissed == true));
    final name = v.patientName ?? '';
    final row = _cellVisitRow(v, start, look, name);
    if (!_canMove) return row;
    final tappable = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _reschedule(v, start),
      child: MouseRegion(
        cursor: canMoveVisit(v) ? SystemMouseCursors.grab : SystemMouseCursors.click,
        child: row,
      ),
    );
    if (!canMoveVisit(v)) return tappable;
    return Draggable<ClinicianCalendarVisitData>(
      data: v,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: SizedBox(width: 170, child: _cellVisitRow(v, start, look, name)),
        ),
      ),
      childWhenDragging: Opacity(opacity: .35, child: row),
      child: tappable,
    );
  }

  Widget _cellVisitRow(ClinicianCalendarVisitData v, DateTime start,
      ({Color color, String label}) look, String name) {
    return Tooltip(
      message: '$name · ${v.discipline ?? ''}'
          '${(v.primaryDiagnosis ?? '').isEmpty ? '' : ' (${v.primaryDiagnosis})'}\n'
          '${v.visitTypeName} · ${DateFormat('h:mm a').format(start)} · ${look.label}',
      waitDuration: const Duration(milliseconds: 400),
      child: SizedBox(
        height: 22,
        child: Row(children: [
          v.waitingForSignature
              ? const WaitingForSignatureIcon(radius: 9)
              : EmrAvatar(url: v.patientImgUrl, name: name, radius: 9),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: emrDisciplineColor(v.disciplineColor),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(v.discipline ?? '',
                style: emrT(9.5, FontWeight.w700, Colors.white)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              '${v.waitingForSignature ? name : name.split(' ').first} · ${DateFormat('h:mm a').format(start)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: emrT(10.5, FontWeight.w500, EmrC.ink2),
            ),
          ),
          const SizedBox(width: 2),
          Container(
            width: 7,
            height: 7,
            decoration:
                BoxDecoration(color: look.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 2),
        ]),
      ),
    );
  }

  /// The picked day's visits, as the Calendar tab's Month list.
  Widget _dayList() {
    final visits = _on(_day);
    final isDue = DateUtils.isSameDay(_day, _due);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(left: 10, bottom: 8),
        child: Text(
          '${DateFormat('EEE, MM/dd/yyyy').format(_day)} · '
          '${visits.length} visit${visits.length == 1 ? '' : 's'}',
          style: emrT(13, FontWeight.w700),
        ),
      ),
      if (widget.recert?.contains(_day) ?? false)
        Container(
          margin: const EdgeInsets.only(left: 10, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _windowBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            const Icon(Icons.event_repeat_rounded, size: 16, color: _windowLine),
            const SizedBox(width: 8),
            Expanded(
              child: Text('In the recert window',
                  style: emrT(12, FontWeight.w600, _windowLine)),
            ),
          ]),
        )
      else if (isDue && widget.recert == null)
        Container(
          margin: const EdgeInsets.only(left: 10, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: EmrC.missed.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            const Icon(Icons.flag_outlined, size: 16, color: EmrC.missed),
            const SizedBox(width: 8),
            Expanded(
              child: Text('$_dueWords on this day',
                  style: emrT(12, FontWeight.w600, EmrC.missed)),
            ),
          ]),
        ),
      Expanded(
        child: visits.isEmpty
            ? const EmrEmptyState('No appointments on this day',
                icon: Icons.event_busy_outlined)
            : ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(scrollbars: false),
                child: ListView(
                  padding: const EdgeInsets.only(left: 10, bottom: 8),
                  children: [
                    for (final v in visits) ...[
                      EmrMonthListCard(
                        visit: v,
                        onTap: _canMove && _startOf(v) != null
                            ? () => _reschedule(v, _startOf(v)!)
                            : null,
                      ),
                      if (widget.assignToMe != null &&
                          v.canAssignToMe == true &&
                          // Held: nobody takes it before the signature.
                          !v.waitingForSignature)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _assignToMe(v),
                            icon: const Icon(Icons.person_add_alt_1_outlined,
                                size: 16),
                            label: const Text('Assign to me'),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
      ),
    ]);
  }
}
