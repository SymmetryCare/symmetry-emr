// Physician Order → "Add a New Discipline" → Submit: the patient's current
// episode on a calendar (ProHealth "Physician Order" calendar), with the
// visits on the server. Days 1-30 pink, 31-60 peach, days with a visit blue.
//
// - An empty day opens Add: a visit for one of the new disciplines, planned
//   in the order (no endpoint creates visits yet).
// - A visit opens Edit. A planned visit can be changed or removed; a server
//   visit's date and time can be changed or the visit cancelled; a completed
//   / missed one only shows its details.
// Save sends, in order: cancels (PATCH .../cancel), moves (PATCH .../move),
// then the new disciplines with their visits (POST .../add-with-visits). What
// fails is listed and stays to retry; what worked is not sent again. Cancel
// drops the changes.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/app/services/time/visit_duration.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/app_bar.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import '../lupa_rules.dart';
import '../lupa_warning.dart';
import 'new_discipline_data.dart';
import 'new_discipline_widgets.dart';

const _kFirst30 = Color(0xFFFFEFEF);
const _kSecond30 = Color(0xFFFFF3E3);
const _kVisitDay = Color(0xFFDAEFF5);
const _kText = Color(0xFF3F3F3F);
const _kSoft = Color(0xFF6F6C6C);
const _kMuted = Color(0xFFBDBDBD);
const _kBlue = Color(0xFF0080B2);
const _kCheck = Color(0xFF33974A);

final _time = DateFormat('h:mm a');
String fmtTime(TimeOfDay t) => _time.format(DateTime(2000, 1, 1, t.hour, t.minute));

const _months = [
  '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class NewDisciplineCalendarScreen extends StatefulWidget {
  const NewDisciplineCalendarScreen({
    super.key,
    required this.source,
    required this.setup,
    required this.added,
    this.planned = const [],
  });

  final NewDisciplineSource source;
  final NewDisciplineSetup setup;

  /// The disciplines the order adds (codes).
  final List<String> added;

  /// Visits planned for them last time this order was saved.
  final List<OrderVisit> planned;

  @override
  State<NewDisciplineCalendarScreen> createState() =>
      _NewDisciplineCalendarScreenState();
}

class _NewDisciplineCalendarScreenState
    extends State<NewDisciplineCalendarScreen> {
  OrderEpisode get _episode => widget.setup.episode;

  final List<OrderVisit> _visits = [];
  final Map<int, int?> _moveReasons = {};

  /// Server visits cancelled here (sent on Save), with the reason picked.
  final List<({OrderVisit visit, int? reasonId})> _toCancel = [];

  /// The server's message for a planned visit it refused, by local id.
  final Map<int, String> _visitErrors = {};

  /// add-with-visits succeeded (a retried Save does not send it again).
  bool _addedOnServer = false;
  int _nextLocalId = -1;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final server = await widget.source.loadVisits(context, widget.setup);
      if (!mounted) return;
      setState(() {
        _visits
          ..clear()
          ..addAll(server)
          ..addAll([
            for (final v in widget.planned)
              if (_episode.contains(v.date))
                OrderVisit(
                    id: _nextLocalId--,
                    date: v.date,
                    start: v.start,
                    end: v.end,
                    discipline: v.discipline),
          ]);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e is String ? e : "The patient's visits could not be loaded.";
        _loading = false;
      });
    }
  }

  // ── Add / Edit ─────────────────────────────────────────────────────────────

  Future<void> _addOn(DateTime day) async {
    if (_loading || _saving) return;
    final r = await showDialog<VisitSlotResult>(
      context: context,
      builder: (_) => VisitSlotPopup(
        episode: _episode,
        disciplines: widget.added,
        date: day,
        discipline: widget.added.first,
      ),
    );
    if (r == null || r.cancelled || !mounted) return;
    setState(() {
      _visits.add(OrderVisit(
        id: _nextLocalId--,
        date: r.date,
        start: r.start,
        end: r.end,
        discipline: r.discipline,
      ));
      _changed = true;
    });
  }

  Future<void> _edit(OrderVisit visit) async {
    if (_loading || _saving) return;
    final reasons = !visit.isNew && !visit.locked
        ? widget.source.loadReasons(context)
        : null;
    final r = await showDialog<VisitSlotResult>(
      context: context,
      builder: (_) => VisitSlotPopup(
        episode: _episode,
        disciplines: visit.isNew ? widget.added : [visit.discipline],
        date: visit.date,
        start: visit.start,
        end: visit.end,
        discipline: visit.discipline,
        editing: true,
        disciplineLocked: !visit.isNew,
        serverVisit: !visit.isNew,
        readOnly: visit.locked,
        error: _visitErrors[visit.id],
        status: visit.status,
        clinician: visit.clinician,
        reasons: reasons,
        reasonId: _moveReasons[visit.id],
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      final i = _visits.indexWhere((v) => v.id == visit.id);
      if (i < 0) return;
      _visitErrors.remove(visit.id);
      if (r.cancelled) {
        _visits.removeAt(i);
        if (!visit.isNew) _toCancel.add((visit: visit, reasonId: r.reasonId));
      } else {
        final changed = !sameDay(r.date, visit.date) ||
            r.start != visit.start ||
            r.end != visit.end;
        _visits[i] = visit.copyWith(
          date: r.date,
          start: r.start,
          end: r.end,
          discipline: r.discipline,
          moved: !visit.isNew && (visit.moved || changed),
        );
        if (!visit.isNew) _moveReasons[visit.id] = r.reasonId;
      }
      _changed = true;
    });
  }

  /// The 30-day periods the visits on the calendar leave under their LUPA
  /// threshold (task 2.6). None until something is planned or changed.
  List<LupaRisk> get _lupaRisks => !_changed
      ? const []
      : lupaRisks(
          widget.setup.lupa,
          [
            for (final v in _visits)
              if (v.status != 'Missed') v.date,
          ],
          today: ClinicTime.today(),
        );

  /// The LUPA the user chose to keep.
  String _lupaKept = '';

  // ── Save / Cancel ──────────────────────────────────────────────────────────

  Future<void> _save() async {
    final missing = [
      for (final code in widget.added)
        if (!_visits.any((v) => v.isNew && v.discipline == code)) code,
    ];
    if (missing.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (_) => StatusPopup.warning(
          'Add at least one visit for ${missing.join(', ')}: click an empty '
          'day on the calendar.',
          title: 'No visits yet',
        ),
      );
      return;
    }
    // Asked once: not again when the same plan's Save is retried.
    final risks = _lupaRisks;
    final asked = risks.map((r) => r.text).join();
    if (asked != _lupaKept) {
      if (!await confirmLupa(context, risks) || !mounted) return;
      _lupaKept = asked;
    }

    setState(() => _saving = true);
    final failed = <String>[];
    String visitLabel(OrderVisit v) =>
        '${v.discipline} visit on ${usDate(v.date)} ${fmtTime(v.start)}';

    // 1. Cancelled server visits: PATCH .../cancel. A failed one comes back
    //    on the calendar.
    for (final c in List.of(_toCancel)) {
      final r = await widget.source
          .cancelVisit(context, c.visit, reasonId: c.reasonId);
      if (!mounted) return;
      _toCancel.remove(c);
      if (!r.ok) {
        _visits.add(c.visit);
        failed.add('${visitLabel(c.visit)} was not cancelled: ${r.message}');
      }
    }

    // 2. Moved server visits: PATCH .../move.
    for (final v in _visits.where((v) => v.moved).toList()) {
      final error = await widget.source
          .moveVisit(context, v, reasonId: _moveReasons[v.id]);
      if (!mounted) return;
      if (error == null) {
        final i = _visits.indexWhere((x) => x.id == v.id);
        if (i >= 0) _visits[i] = v.copyWith(moved: false);
      } else {
        failed.add('${visitLabel(v)} was not moved: $error');
      }
    }

    // 3. New disciplines + their planned visits: POST .../add-with-visits.
    var scheduled = _addedOnServer;
    var notAvailable = false;
    var waiting = 0;
    if (!_addedOnServer) {
      final planned = _visits.where((v) => v.isNew).toList();
      final r = await widget.source.addDisciplinesWithVisits(
          context, widget.setup, widget.added, planned);
      if (!mounted) return;
      if (r.ok) {
        _addedOnServer = scheduled = true;
        waiting = r.waitingForSignature;
      } else if (r.notAvailable) {
        notAvailable = true;
      } else {
        _visitErrors
          ..clear()
          ..addAll(r.visitErrors);
        final byId = {for (final v in planned) v.id: v};
        failed
          ..addAll([
            for (final e in r.visitErrors.entries)
              if (byId[e.key] != null) '${visitLabel(byId[e.key]!)}: ${e.value}',
          ])
          ..addAll(r.otherErrors);
        if (r.visitErrors.isEmpty && r.otherErrors.isEmpty) {
          failed.add('${widget.added.join(', ')} not added: ${r.message}');
        }
      }
    }
    setState(() => _saving = false);

    if (failed.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (_) => StatusPopup(
          kind: StatusKind.error,
          title: 'Not everything was saved',
          message: 'Fix these and press Save again:',
          items: failed,
        ),
      );
      return;
    }
    if (notAvailable) {
      await showDialog<void>(
        context: context,
        builder: (_) => const StatusPopup(
          kind: StatusKind.info,
          title: 'Kept in the order',
          message: "The server can't schedule these visits yet, so they are "
              'kept in this Physician Order until it can.',
        ),
      );
      if (!mounted) return;
    }
    if (waiting > 0) {
      await showDialog<void>(
        context: context,
        builder: (_) => StatusPopup(
          kind: StatusKind.info,
          title: 'Waiting for signature',
          message: waitingForSignatureMessage(waiting),
        ),
      );
      if (!mounted) return;
    }

    Navigator.of(context).pop(NewDisciplineOrder(
      added: widget.added,
      episode: _episode,
      visits: List.of(_visits),
      scheduled: scheduled,
    ));
  }

  Future<void> _cancel() async {
    if (_saving) return;
    if (!_changed) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Discard changes?',
        message: 'The visits you added or changed on this calendar will not be kept.',
        confirmText: 'Discard',
        cancelText: 'Keep editing',
        danger: true,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final numbers = visitNumbers(_visits);
    return PopScope(
      canPop: !_changed && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: PreferredSize(
          preferredSize: const Size(double.maxFinite, 100),
          child: ApplicationEmrAppBar(
            headingText: 'Physician Order',
            body: const [Expanded(child: SizedBox())],
          ),
        ),
        body: LayoutBuilder(builder: (context, box) {
          final side = box.maxWidth >= 1100
              ? 96.0
              : (box.maxWidth >= 700 ? 40.0 : 16.0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EmrLoadingBar(loading: _loading || _saving),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 12, side, 4),
                child: _topBar(side),
              ),
              if (_loadError != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 0),
                  child: _errorBanner(),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: LupaWarning(_lupaRisks,
                    margin: EdgeInsets.fromLTRB(side, 8, side, 0)),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(side, 12, side, 24),
                  child: LayoutBuilder(builder: (context, c) {
                    const minWidth = 700.0;
                    final cal = _calendar(numbers);
                    if (c.maxWidth >= minWidth) return cal;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: minWidth, child: cal),
                    );
                  }),
                ),
              ),
              _bottomBar(),
            ],
          );
        }),
      ),
    );
  }

  Widget _topBar(double side) {
    final codes = <String>{
      ...widget.setup.careTeam.map((d) => d.code),
      ..._visits.map((v) => v.discipline),
      ...widget.added,
    };
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: _cancel,
              icon: const Icon(Icons.arrow_back, size: 20, color: _kText),
            ),
            SizedBox(width: side > 70 ? side - 70 : 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Add a New Discipline · ${usDate(_episode.start)} - ${usDate(_episode.end)}',
                    style: TextStyle(
                        fontSize: FontSize.s14,
                        fontWeight: FontWeight.w600,
                        color: ColorManager.mediumgrey)),
                Text(
                    'Click an empty day to plan a visit, or a visit to change it.',
                    style: TextStyle(
                        fontSize: FontSize.s11,
                        color: ColorManager.mediumgrey)),
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final code in codes)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: disciplineColor(code), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Text(widget.added.contains(code) ? '$code (new)' : code,
                      style: TextStyle(
                          fontSize: FontSize.s11,
                          fontWeight: widget.added.contains(code)
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _kSoft)),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _errorBanner() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: ColorManager.red.withAlpha(20),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: ColorManager.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_loadError!,
                  style: TextStyle(fontSize: FontSize.s12, color: ColorManager.red)),
            ),
            TextButton(
              key: const ValueKey('ndCalendarRetry'),
              onPressed: _load,
              child: const Text('Try again'),
            ),
          ],
        ),
      );

  Widget _calendar(Map<int, int> numbers) {
    final days = _episode.calendarDays();
    const headers = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      children: [
        Row(
          children: [
            for (final h in headers)
              Expanded(
                child: Center(
                  child: Text(h,
                      style: const TextStyle(fontSize: FontSize.s12, color: _kSoft)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (int w = 0; w < days.length ~/ 7; w++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (int i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _cell(days[w * 7 + i], numbers)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(DateTime day, Map<int, int> numbers) {
    final n = _episode.dayNumber(day);
    final visits = _visits.where((v) => sameDay(v.date, day)).toList()
      ..sort((a, b) => (numbers[a.id] ?? 0) - (numbers[b.id] ?? 0));
    final inEpisode = n > 0;
    final bg = !inEpisode
        ? Colors.white
        : visits.isNotEmpty
            ? _kVisitDay
            : (n <= 30 ? _kFirst30 : _kSecond30);
    final shown = visits.take(2).toList();
    final more = visits.length - shown.length;
    final isToday = sameDay(day, ClinicTime.today());
    final dayText = day.day == 1 ? '${_months[day.month]} 1' : '${day.day}';
    final marker = n == 1
        ? 'Episode Starts'
        : n == 31
            ? 'Start of 2nd 30 days'
            : null;
    final busy = _loading || _saving;

    return Material(
      color: bg,
      child: InkWell(
        key: ValueKey('ndDay-${ClinicTime.ymd(day)}'),
        onTap: !inEpisode || busy
            ? null
            : () => visits.isEmpty ? _addOn(day) : _edit(visits.first),
        hoverColor: Colors.black.withAlpha(8),
        child: Container(
          height: 92,
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 4),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      isToday
                          ? Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                  color: _kBlue, shape: BoxShape.circle),
                              child: Text('${day.day}',
                                  style: const TextStyle(
                                      fontSize: FontSize.s11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white)),
                            )
                          : Text(dayText,
                              style: TextStyle(
                                  fontSize: FontSize.s13,
                                  color: inEpisode ? _kText : _kMuted)),
                      if (marker != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(marker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: FontSize.s10,
                                  fontWeight: FontWeight.w700,
                                  color: _kBlue)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_loading && inEpisode)
                    const EmrShimmer(child: EmrShimmerBox(width: 70, height: 10))
                  else
                    for (final v in shown)
                      _VisitLabel(
                        visit: v,
                        number: numbers[v.id] ?? 0,
                        error: _visitErrors[v.id],
                        onTap: busy ? null : () => _edit(v),
                      ),
                ],
              ),
              if (inEpisode && visits.isNotEmpty && !busy)
                Positioned(
                  top: -6,
                  right: -4,
                  child: IconButton(
                    tooltip: 'Plan another visit',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    onPressed: () => _addOn(day),
                    icon: const Icon(Icons.add, color: _kSoft),
                  ),
                ),
              if (more > 0)
                Positioned(
                  right: 2,
                  bottom: 0,
                  child: Text('+$more more',
                      style: const TextStyle(
                          fontSize: FontSize.s10, color: _kBlue)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 6,
                offset: const Offset(0, -2)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NdOutlinePill(
                key: const ValueKey('ndCalendarCancel'),
                text: 'Cancel',
                onPressed: _saving ? null : _cancel),
            const SizedBox(width: 14),
            NdSolidPill(
                key: const ValueKey('ndCalendarSave'),
                text: _saving ? 'Saving…' : 'Save',
                enabled: !_loading && !_saving && _loadError == null,
                onPressed: _save),
          ],
        ),
      );
}

class _VisitLabel extends StatelessWidget {
  const _VisitLabel({
    required this.visit,
    required this.number,
    required this.onTap,
    this.error,
  });

  final OrderVisit visit;
  final int number;
  final VoidCallback? onTap;

  /// The server's message when it refused this planned visit.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final who = visit.clinician.isEmpty ? 'Unassigned' : visit.clinician;
    final tag = visit.isNew
        ? 'Planned'
        : visit.moved
            ? 'Moved'
            : visit.status;
    return Tooltip(
      message: error ??
          '${visit.discipline} · ${fmtTime(visit.start)} - '
              '${fmtTime(visit.end)} · $who${tag.isEmpty ? '' : ' · $tag'}',
      waitDuration: const Duration(milliseconds: 400),
      child: InkWell(
        key: ValueKey('ndVisit-${visit.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3, right: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text('Visit #$number | ${visit.discipline}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: FontSize.s10,
                            fontWeight: FontWeight.w700,
                            color: disciplineColor(visit.discipline))),
                  ),
                  if (error != null) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.error, size: 11, color: ColorManager.red),
                  ],
                  if (visit.status == 'Completed') ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.check, size: 10, color: _kCheck),
                  ],
                ],
              ),
              Text(
                  visit.isNew || visit.moved || visit.status == 'Missed'
                      ? '$tag · $who'
                      : who,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: FontSize.s10,
                      fontStyle: visit.isNew || visit.moved
                          ? FontStyle.italic
                          : FontStyle.normal,
                      color: visit.status == 'Missed'
                          ? ColorManager.red
                          : _kSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ADD / EDIT VISIT POPUP
// ─────────────────────────────────────────────────────────────────────────────

/// What the Add / Edit popup gave back. [cancelled] = "Cancel Visit" on a
/// planned visit (it is removed).
class VisitSlotResult {
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;
  final String discipline;
  final int? reasonId;
  final bool cancelled;
  const VisitSlotResult({
    required this.date,
    required this.start,
    required this.end,
    required this.discipline,
    this.reasonId,
    this.cancelled = false,
  });
}

class VisitSlotPopup extends StatefulWidget {
  const VisitSlotPopup({
    super.key,
    required this.episode,
    required this.disciplines,
    required this.date,
    this.start = const TimeOfDay(hour: 8, minute: 0),
    TimeOfDay? end,
    this.discipline,
    this.editing = false,
    this.disciplineLocked = false,
    this.serverVisit = false,
    this.readOnly = false,
    this.status = '',
    this.clinician = '',
    this.reasons,
    this.reasonId,
    this.error,
  }) : end = end ?? const TimeOfDay(hour: 9, minute: 0);

  final OrderEpisode episode;
  final List<String> disciplines;
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;
  final String? discipline;
  final bool editing;

  /// A server visit: its discipline can't change.
  final bool disciplineLocked;

  /// Completed / missed / not this user's to move: details only.
  final bool readOnly;

  /// A visit on the server: "Cancel Visit" cancels it on Save.
  final bool serverVisit;
  final String status;
  final String clinician;

  /// Reschedule reasons for a server visit (optional pick); null = none.
  final Future<List<MoveReason>>? reasons;
  final int? reasonId;

  /// Why the server refused this visit last Save.
  final String? error;

  @override
  State<VisitSlotPopup> createState() => _VisitSlotPopupState();
}

class _VisitSlotPopupState extends State<VisitSlotPopup> {
  late DateTime _date = widget.date;
  late TimeOfDay _start = widget.start;
  late TimeOfDay _end = widget.end;
  late String? _discipline = widget.discipline;
  late int? _reasonId = widget.reasonId;
  String? _error;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.episode.start,
      lastDate: widget.episode.end,
    );
    if (d != null) setState(() => _date = dayOnly(d));
  }

  Future<void> _pickStart() async {
    final t = await showTimePicker(context: context, initialTime: _start);
    if (t == null) return;
    setState(() {
      _start = t;
      _end = t.defaultEnd;
      _error = null;
    });
  }

  Future<void> _pickEnd() async {
    final t = await showTimePicker(context: context, initialTime: _end);
    if (t == null) return;
    setState(() {
      _end = t;
      _error = null;
    });
  }

  void _submit() {
    if (_discipline == null) {
      setState(() => _error = 'Select a discipline.');
      return;
    }
    if (!endAfterStart(_start, _end)) {
      setState(() => _error = 'End Time must be after Start Time.');
      return;
    }
    Navigator.of(context).pop(VisitSlotResult(
      date: _date,
      start: _start,
      end: _end,
      discipline: _discipline!,
      reasonId: _reasonId,
    ));
  }

  Future<void> _cancelVisit() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Cancel this visit?',
        message: widget.serverVisit
            ? 'The visit on ${usDate(_date)} will be cancelled when you press Save.'
            : 'The visit on ${usDate(_date)} will be taken off the calendar.',
        confirmText: 'Cancel Visit',
        cancelText: 'Keep',
        danger: true,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (yes != true || !mounted) return;
    Navigator.of(context).pop(VisitSlotResult(
      date: _date,
      start: _start,
      end: _end,
      discipline: _discipline ?? '',
      reasonId: _reasonId,
      cancelled: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ro = widget.readOnly;
    final timeError = _error != null && _error!.startsWith('End');
    return DialogueTemplate(
      width: 420,
      title: ro ? 'Visit' : (widget.editing ? 'Edit' : 'Add'),
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: 22, top: 2),
      body: [
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.error != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: ColorManager.red.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(widget.error!,
                      style: TextStyle(
                          fontSize: FontSize.s11, color: ColorManager.red)),
                ),
              if (widget.editing &&
                  (widget.status.isNotEmpty || widget.clinician.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    [
                      if (widget.clinician.isNotEmpty) widget.clinician,
                      if (widget.status.isNotEmpty) widget.status,
                    ].join(' · '),
                    style: ndValue(ColorManager.mediumgrey)
                        .copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
              _field('Select Date', usDate(_date), Icons.calendar_month_outlined,
                  ro ? null : _pickDate, key: 'ndDate'),
              _field('Start Time', fmtTime(_start), Icons.timer_outlined,
                  ro ? null : _pickStart, key: 'ndStart'),
              _field('End Time', fmtTime(_end), Icons.timer_outlined,
                  ro ? null : _pickEnd, key: 'ndEnd', error: timeError),
              Text('Discipline', style: ndLabel()),
              const SizedBox(height: 6),
              NdDropdown(
                key: const ValueKey('ndVisitDiscipline'),
                value: _discipline,
                items: widget.disciplines,
                hint: 'Select discipline',
                error: _error != null && !timeError,
                onChanged: ro || widget.disciplineLocked
                    ? null
                    : (v) => setState(() {
                          _discipline = v;
                          _error = null;
                        }),
              ),
              if (widget.reasons != null && !ro) _reasonField(),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: TextStyle(
                        fontSize: FontSize.s11, color: ColorManager.red)),
              ],
            ],
          ),
        ),
      ],
      bottomButtons: ro
          ? NdSolidPill(
              key: const ValueKey('ndVisitClose'),
              text: 'Close',
              width: 110,
              onPressed: () => Navigator.of(context).pop())
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                widget.editing
                    ? NdOutlinePill(
                        key: const ValueKey('ndCancelVisit'),
                        text: 'Cancel Visit',
                        width: 110,
                        onPressed: _cancelVisit)
                    : NdOutlinePill(
                        key: const ValueKey('ndCancel'),
                        text: 'Cancel',
                        width: 110,
                        onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 14),
                NdSolidPill(
                    key: const ValueKey('ndVisitSubmit'),
                    text: 'Submit',
                    width: 110,
                    onPressed: _submit),
              ],
            ),
    );
  }

  /// Optional reschedule reason for a server visit.
  Widget _reasonField() => FutureBuilder<List<MoveReason>>(
        future: widget.reasons,
        builder: (context, snap) {
          final reasons = snap.data ?? const <MoveReason>[];
          if (snap.connectionState == ConnectionState.done && reasons.isEmpty) {
            return const SizedBox.shrink();
          }
          final labels = {for (final r in reasons) '${r.id}': r.label};
          return Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reason for change (optional)', style: ndLabel()),
                const SizedBox(height: 6),
                NdDropdown(
                  key: const ValueKey('ndMoveReason'),
                  value: _reasonId?.toString(),
                  items: labels.keys.toList(),
                  hint: snap.connectionState == ConnectionState.done
                      ? 'Select reason'
                      : 'Loading…',
                  labelOf: (id) => labels[id] ?? id,
                  onChanged: (v) =>
                      setState(() => _reasonId = int.tryParse(v ?? '')),
                ),
              ],
            ),
          );
        },
      );

  Widget _field(String label, String value, IconData icon, VoidCallback? onTap,
          {required String key, bool error = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ndLabel()),
            const SizedBox(height: 6),
            InkWell(
              key: ValueKey(key),
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: onTap == null ? const Color(0xFFF6F6F6) : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: error ? ColorManager.red : kNdFieldBorder),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(value, style: ndValue())),
                    Icon(icon, size: 20, color: kNdText),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
