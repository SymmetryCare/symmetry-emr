import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_rules.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/waiting_for_signature.dart';
import 'package:symmetry_emr/app/resources/color.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'schedule_calendar_rules.dart';

// ─── Episode Dropdown Widget ──────────────────────────────────────────────────
class EpisodeChartDropdown extends StatefulWidget {
  final EpisodeChartDropdownData? value;
  final List<EpisodeChartDropdownData> items;
  final void Function(EpisodeChartDropdownData?)? onChanged;
  final double? width;
  final double? height;

  const EpisodeChartDropdown({
    Key? key,
    this.value,
    required this.items,
    this.onChanged,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  State<EpisodeChartDropdown> createState() => _EpisodeChartDropdownState();
}

class _EpisodeChartDropdownState extends State<EpisodeChartDropdown> {
  EpisodeChartDropdownData? _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.value;
  }

  @override
  void didUpdateWidget(EpisodeChartDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      setState(() => _selectedValue = widget.value);
    }
  }

  void _showDropdownDialog() async {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final result = await showDialog<EpisodeChartDropdownData>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (BuildContext context) {
        return Stack(
          children: [
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: widget.width ?? size.width,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: SingleChildScrollView(
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: widget.items.length,
                        itemBuilder: (context, index) {
                          final ep = widget.items[index];
                          final isSelected =
                              _selectedValue?.ptEpisodeId == ep.ptEpisodeId;
                          return InkWell(
                            onTap: () => Navigator.of(context).pop(ep),
                            child: Container(
                              color: isSelected
                                  ? Colors.blue.shade50
                                  : Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Text(
                                ep.pickerLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color:  Color(0xFF444444),
                                  fontWeight: FontWeight.w500,

                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result != null) {
      setState(() {
        _selectedValue = result;
        widget.onChanged?.call(result);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = widget.items.isNotEmpty;
    return SizedBox(
      width: widget.width ?? 260,
      height: widget.height ?? 28,
      child: InkWell(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        // No point opening the picker if there's nothing to pick.
        onTap: hasItems ? _showDropdownDialog : null,
        child: Container(
          padding:
          const EdgeInsets.only(bottom: 3, top: 5, left: 12, right: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDDDDDD)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  !hasItems
                      ? 'No episodes found!'
                      : (_selectedValue?.pickerLabel ?? 'Select Episode'),
                  style: const TextStyle(
                    fontSize: 11, color: Color(0xFF444444), fontWeight: FontWeight.w500,),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down,
                  size: 16, color: Color(0xFF888888)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _calendarBlue = Color(0xFF008ABD);
const _calendarCheck = Color(0xFF008000);
const _calendarWeekdayHeight = 28.0;
const _calendarCellHeight = 80.0;
const _calendarRowGap = 6.0;
const _calendarColumnGap = 3.0;

// ─── CalEvent model ───────────────────────────────────────────────────────────
class CalEvent {
  final String label;
  final Color color;
  final bool hasCheck;
  final bool isMilestone;

  /// Held until its Physician Order is signed (task 3.3): shows an hourglass.
  final bool waitingForSignature;
  const CalEvent(this.label, this.color,
      {this.hasCheck = false,
      this.isMilestone = false,
      this.waitingForSignature = false});
}

// ─── Episode range model ──────────────────────────────────────────────────────
// One entry per episode (all episodes, not just the selected one). Used by
// _MultiMonthGrid to zone-color every date on the calendar according to
// whichever episode it falls under, so all episodes are visible at once.
class _EpisodeRange {
  final int ptEpisodeId;
  final DateTime from;
  final DateTime to;
  _EpisodeRange({
    required this.ptEpisodeId,
    required this.from,
    required this.to,
  });
}

// ─── Page ─────────────────────────────────────────────────────────────────────
class PatientSchedulePage extends StatefulWidget {
  final int ptId;
  const PatientSchedulePage({super.key, required this.ptId});

  @override
  State<PatientSchedulePage> createState() => _PatientSchedulePageState();
}

class _PatientSchedulePageState extends State<PatientSchedulePage> {
  // ── Episode dropdown ────────────────────────────────────────────────────────
  List<EpisodeChartDropdownData> _episodeList = [];
  EpisodeChartDropdownData? _selectedEpisode;

  // ── Schedule data for ALL episodes ──────────────────────────────────────────
  // We fetch every episode's schedule up front and cache it here. Only the
  // selected episode's schedule is actually shown on the calendar, but
  // caching all of them means switching the dropdown doesn't need a new
  // network call, and lets us find the true last episode's end date.
  List<PatientScheduleData> _schedules = [];
  // LUPA numbers only apply to whichever episode is picked in the dropdown.
  LupaData? _lupaData;

  // ── Daily visit list (right panel) ─────────────────────────────────────────
  final _dailyStream =
  StreamController<List<PatientDailyVisitData>>();
  DateTime? _selected;

  bool _loadingEpisodes = true;
  bool _loadingSchedules = false;

  // Visits assigned, moved or added elsewhere (RIS Scheduler, another
  // clinician) show without a page reload: fetched again quietly.
  static const _refreshEvery = Duration(seconds: 30);
  Timer? _refreshTimer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
    _refreshTimer = Timer.periodic(_refreshEvery, (_) => _refreshQuietly());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _dailyStream.close();
    super.dispose();
  }

  // ── Quiet refresh: the same episodes and schedules again, keeping the
  // picked episode and day; no loading shimmer. A failed call keeps what is
  // shown. ─────────────────────────────────────────────────────────────────────
  Future<void> _refreshQuietly() async {
    if (_refreshing || _loadingEpisodes || _loadingSchedules || !mounted) return;
    _refreshing = true;
    try {
      final data = await getEpisodeChartDropdown(context, widget.ptId);
      if (!mounted || data.isEmpty) return;
      final results = await Future.wait(
        data.map((ep) => getPatientSchedule(context, widget.ptId, ep.ptEpisodeId)),
      );
      if (!mounted) return;
      final schedules = <PatientScheduleData>[];
      for (var i = 0; i < data.length; i++) {
        final fresh = results[i];
        if (fresh != null) {
          schedules.add(fresh);
        } else {
          for (final old in _schedules) {
            if (old.episode.ptEpisodeId == data[i].ptEpisodeId) schedules.add(old);
          }
        }
      }
      final keep = _selectedEpisode?.ptEpisodeId;
      EpisodeChartDropdownData? picked;
      for (final e in data) {
        if (e.ptEpisodeId == keep) picked = e;
      }
      setState(() {
        _episodeList = data;
        _selectedEpisode = picked ?? episodeInEffect(data);
        _schedules = schedules;
      });
      if (_selected != null) await _loadDailyVisits(_selected!);
    } finally {
      _refreshing = false;
    }
  }

  // ── Load episode dropdown ───────────────────────────────────────────────────
  Future<void> _loadEpisodes() async {
    setState(() => _loadingEpisodes = true);
    final data =
    await getEpisodeChartDropdown(context, widget.ptId);
    setState(() {
      _episodeList = data;
      _loadingEpisodes = false;
      // Open on the episode in effect, not on one that is over or one that a
      // recert has created but that has not started yet.
      _selectedEpisode = episodeInEffect(data);
    });
    if (data.isNotEmpty) {
      await _loadAllSchedules(data);
      await _loadLupaForSelected(_selectedEpisode!);
    }
  }

  // ── Load schedules for every episode (cached; only the selected one is
  // shown, but we need every episode's range to know where the *last*
  // episode ends) ─────────────────────────────────────────────────────────────
  Future<void> _loadAllSchedules(
      List<EpisodeChartDropdownData> episodes) async {
    setState(() {
      _loadingSchedules = true;
      _schedules = [];
      _selected = null;
    });

    // Fetch every episode's schedule in parallel.
    final results = await Future.wait(
      episodes.map(
            (ep) => getPatientSchedule(context, widget.ptId, ep.ptEpisodeId),
      ),
    );
    final schedules = results.whereType<PatientScheduleData>().toList();

    setState(() {
      _schedules = schedules;
      _loadingSchedules = false;
    });

    // clear daily panel
    _dailyStream.add([]);
  }

  // ── Load LUPA numbers for whichever episode is picked in the dropdown ──────
  Future<void> _loadLupaForSelected(EpisodeChartDropdownData episode) async {
    setState(() => _lupaData = null);
    final lupa = await getLupa(context, widget.ptId, episode.ptEpisodeId);
    if (!mounted) return;
    setState(() => _lupaData = lupa);
  }

  // ── Derived: the selected episode's cached schedule ─────────────────────────
  // No network call — the schedule was already fetched in _loadAllSchedules.
  PatientScheduleData? get _selectedSchedule {
    if (_selectedEpisode == null) return null;
    for (final s in _schedules) {
      if (s.episode.ptEpisodeId == _selectedEpisode!.ptEpisodeId) return s;
    }
    return null;
  }

  // ── Derived: only the SELECTED episode's events (start/mid/end + visits) ───
  Map<String, List<CalEvent>> get _selectedEvents {
    final schedule = _selectedSchedule;
    if (schedule == null) return {};
    return _buildEventsFromSchedule(schedule);
  }

  // ── Derived: only the SELECTED episode's date range, for zone coloring ─────
  _EpisodeRange? get _selectedRange {
    final schedule = _selectedSchedule;
    if (schedule == null) return null;
    return _EpisodeRange(
      ptEpisodeId: schedule.episode.ptEpisodeId,
      from: ClinicTime.parse(schedule.episode.episodeFrom)!,
      to: ClinicTime.parse(schedule.episode.episodeTo)!,
    );
  }

  // ── Build events map from real schedule data ────────────────────────────────
  Map<String, List<CalEvent>> _buildEventsFromSchedule(
      PatientScheduleData schedule) {
    final Map<String, List<CalEvent>> result = {};

    // Episode start marker
    final epFrom = schedule.episode.episodeFrom;
    final epFromKey = epFrom.substring(0, 10); // YYYY-MM-DD
    result.putIfAbsent(epFromKey, () => []);
    result[epFromKey]!
        .insert(0, const CalEvent('Episode Starts', _calendarBlue,
            isMilestone: true));

    // 2nd 30 day start marker: episode day 31, the 2nd billing period.
    final midKey = _dateKey(scheduleSecondPeriodStart(DateUtils.dateOnly(ClinicTime.parse(epFrom)!)));
    result.putIfAbsent(midKey, () => []);
    result[midKey]!
        .insert(0, const CalEvent('Start of 2nd 30 days', _calendarBlue,
            isMilestone: true));

    // Episode end marker
    final epTo = schedule.episode.episodeTo;
    final epToKey = epTo.substring(0, 10);
    result.putIfAbsent(epToKey, () => []);
    result[epToKey]!
        .insert(0, const CalEvent('Episode Ends', _calendarBlue,
            isMilestone: true));

    // Visits
    for (final visit in schedule.visits) {
      final key = visit.visitDate.substring(0, 10);
      final discipline = visit.discipline;
      result.putIfAbsent(key, () => []);
      result[key]!.add(
        CalEvent(
          // Short names, as in the design: "OT Revisit", "PTA Missed Visit".
          scheduleVisitLabel(
              discipline.abbreviation, visit.visitTypeName, visit.status),
          scheduleDisciplineColors[discipline.abbreviation.toUpperCase()] ??
              Color(int.tryParse(discipline.color.replaceFirst('#', '0xFF')) ??
                  0xFF757575),
          hasCheck: visit.status.toLowerCase() == 'completed',
          waitingForSignature: visit.waitingForSignature,
        ),
      );
    }

    return result;
  }

  // ── Load daily visits for selected date ─────────────────────────────────────
  Future<void> _loadDailyVisits(DateTime date) async {
    final dateStr = _dateKey(date);
    final data = await getPatientDailyVisitList(
        context, widget.ptId, dateStr);
    _dailyStream.add(data);
  }

  // ── The weeks shown: only those of the selected episode ─────────────────
  // From the Sunday of the week the episode starts to the Saturday of the
  // week it ends (the current month until an episode has loaded).
  DateTime get _gridStart {
    final sel = _selectedRange;
    if (sel != null) return scheduleGridStart(DateUtils.dateOnly(sel.from));
    final now = DateTime.now();
    return scheduleGridStart(DateTime(now.year, now.month, 1));
  }

  DateTime get _gridEnd {
    final sel = _selectedRange;
    if (sel != null) return scheduleGridEnd(DateUtils.dateOnly(sel.to));
    final now = DateTime.now();
    return scheduleGridEnd(DateTime(now.year, now.month + 1, 0));
  }

  @override
  Widget build(BuildContext context) {
    // Concrete height for the calendar/visit-list row, computed from the
    // grid's actual row count — this row no longer sits under a bounded
    // Expanded ancestor, so it needs to size itself explicitly rather than
    // relying on CrossAxisAlignment.stretch against an unbounded parent.
    final gridRows = _MultiMonthGrid.rowCountFor(_gridStart, _gridEnd);
    const double calendarHeaderH = 44;
    final double calendarBlockHeight = calendarHeaderH +
        _calendarWeekdayHeight +
        gridRows * _calendarCellHeight +
        (gridRows - 1) * _calendarRowGap;

    return ColoredBox(
      color: Colors.white,
      child: EmrLoadSwitch(
          loading: _loadingEpisodes,
          skeleton: const Padding(
            padding: EdgeInsets.only(top: 20),
            child: SizedBox(
              height: 44 + 28 + 5 * 95,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: EmrCalendarGridShimmer(rows: 5)),
                  Expanded(flex: 3, child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 6)),
                ],
              ),
            ),
          ),
          builder: (context) => Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            height: calendarBlockHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Left: header + calendar ──────────────────
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                    children: [
                      _CalendarHeader(
                        episodeList: _episodeList,
                        selectedEpisode: _selectedEpisode,
                        lupaData: _lupaData,
                        onEpisodeChanged: (ep) {
                          if (ep == null) return;
                          // Schedule is already cached from _loadAllSchedules,
                          // so switching episodes is just a state update plus
                          // a LUPA refresh — no calendar reload needed.
                          setState(() {
                            _selectedEpisode = ep;
                            _selected = null;
                          });
                          _dailyStream.add([]);
                          _loadLupaForSelected(ep);
                        },
                      ),
                      Expanded(
                        child: EmrLoadSwitch(
                            loading: _loadingSchedules,
                            skeleton: const EmrSkeletonFit(
                                child: SizedBox(
                                    height: 30 + 6 * 95,
                                    child: EmrCalendarGridShimmer(rows: 6))),
                            builder: (_) => _MultiMonthGrid(
                          gridStart: _gridStart,
                          gridEnd: _gridEnd,
                          events: _selectedEvents,
                          selected: _selected,
                          selectedRange: _selectedRange,
                          onDateTap: (d) {
                            setState(() => _selected = d);
                            _loadDailyVisits(d);
                          },
                        ),
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Right: header + visit list ────────────────
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                    children: [
                      _VisitListHeader(selectedDate: _selected),
                      Expanded(
                        child: _DailyVisitList(
                            stream: _dailyStream.stream),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─── Calendar Header ──────────────────────────────────────────────────────────
class _CalendarHeader extends StatelessWidget {
  final List<EpisodeChartDropdownData> episodeList;
  final EpisodeChartDropdownData? selectedEpisode;
  final LupaData? lupaData;
  final void Function(EpisodeChartDropdownData?) onEpisodeChanged;

  const _CalendarHeader({
    required this.episodeList,
    required this.selectedEpisode,
    required this.lupaData,
    required this.onEpisodeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lupa = lupaData;

    return Container(
      height: 44,
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 15),
          EpisodeChartDropdown(
            value: selectedEpisode,
            items: episodeList,
            width: 260,
            onChanged: onEpisodeChanged,
          ),
          Expanded(
            child: Center(
              child: lupa == null
                  ? const SizedBox()
                  : LupaLine(first30: lupa.first30, second30: lupa.second30),
            ),
          ),
          // Balances the dropdown, so the LUPA line sits in the middle.
          const SizedBox(width: 275),
        ],
      ),
    );
  }
}

/// "LUPA: 1st 30: 3 of 5, 2nd 30: 0 of 3": visits done of the visits the
/// period needs. Green when enough are done or still planned, red when not.
/// A period without a threshold (Medicare not primary, OASIS not finished)
/// shows its count alone, "1st 30 - 6", as in the design: the first 30 days
/// green and the second red.
class LupaLine extends StatelessWidget {
  final LupaPeriodData first30;
  final LupaPeriodData second30;
  const LupaLine({super.key, required this.first30, required this.second30});

  static const _green = Color(0xFF008000);
  static const _red = Color(0xFFD32F2F);
  static const _ink = Color(0xFF333333);

  static String _text(String name, LupaPeriodData p) => p.threshold == null
      ? '$name - ${p.completedVisits}'
      : '$name: ${p.completedVisits} of ${p.threshold}';

  static Color _color(LupaPeriodData p, Color noThreshold) {
    final threshold = p.threshold;
    if (threshold == null) return noThreshold;
    if (isLupa(p.totalVisits, threshold)) return _red;
    return p.totalVisits == 0 ? _ink : _green;
  }

  static String? _hint(String name, LupaPeriodData p) => p.threshold == null
      ? null
      : '$name days: ${p.completedVisits} done, ${p.totalVisits} planned in '
          'all, ${p.threshold} needed for full payment';

  @override
  Widget build(BuildContext context) {
    final hints = [
      _hint('1st 30', first30),
      _hint('2nd 30', second30),
    ].nonNulls.join('\n');
    final line = Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        children: [
          const TextSpan(text: 'LUPA: ', style: TextStyle(color: _ink)),
          TextSpan(
              text: '${_text('1st 30', first30)}, ',
              style: TextStyle(color: _color(first30, _green))),
          TextSpan(
              text: _text('2nd 30', second30),
              style: TextStyle(color: _color(second30, _red))),
        ],
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: hints.isEmpty ? line : Tooltip(message: hints, child: line),
    );
  }
}

// ─── Visit List Header ────────────────────────────────────────────────────────
class _VisitListHeader extends StatelessWidget {
  final DateTime? selectedDate;
  const _VisitListHeader({this.selectedDate});

  String get _dateLabel {
    final d = selectedDate ?? DateTime.now();
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$mm/$dd/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          Text(
            _dateLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF555555),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Episode Grid ─────────────────────────────────────────────────────────────
// The weeks of the selected episode, Sunday first, coloured by zone (eval
// window, 1st 30, 2nd 30, recert window).
class _MultiMonthGrid extends StatelessWidget {
  final DateTime gridStart;
  final DateTime gridEnd;
  final Map<String, List<CalEvent>> events;
  final DateTime? selected;
  final _EpisodeRange? selectedRange;
  final ValueChanged<DateTime> onDateTap;

  static const _dow = [
    'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'
  ];

  const _MultiMonthGrid({
    required this.gridStart,
    required this.gridEnd,
    required this.events,
    required this.selected,
    required this.selectedRange,
    required this.onDateTap,
  });

  /// The weeks from [start] (a Sunday) to [end] (a Saturday).
  static int rowCountFor(DateTime start, DateTime end) =>
      (DateTime.utc(end.year, end.month, end.day)
                  .difference(DateTime.utc(start.year, start.month, start.day))
                  .inDays +
              1) ~/
          7;

  List<DateTime> _buildDays() {
    final count = rowCountFor(gridStart, gridEnd) * 7;
    return [
      for (var i = 0; i < count; i++)
        DateTime(gridStart.year, gridStart.month, gridStart.day + i),
    ];
  }

  ScheduleZone _zoneOf(DateTime date) {
    final range = selectedRange;
    if (range == null) return ScheduleZone.outside;
    return scheduleZoneOf(date, range.from, range.to);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = _buildDays();
    final rows = days.length ~/ 7;
    final range = selectedRange;
    final recertFrom = range == null ? null : scheduleZoneStart(DateUtils.dateOnly(range.from), ScheduleZone.recertWindow);
    final recertStart = recertFrom == null || recertFrom.isAfter(DateUtils.dateOnly(range!.to)) ? null : recertFrom;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        children: [
          SizedBox(
            height: _calendarWeekdayHeight,
            child: Row(
              children: [
                for (var col = 0; col < _dow.length; col++) ...[
                  if (col > 0) const SizedBox(width: _calendarColumnGap),
                  Expanded(
                    child: Center(
                      child: Text(
                        _dow[col],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (var row = 0; row < rows; row++) ...[
            if (row > 0) const SizedBox(height: _calendarRowGap),
            SizedBox(
              height: _calendarCellHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 7; col++) ...[
                    if (col > 0) const SizedBox(width: _calendarColumnGap),
                    Expanded(
                      child: _dayCell(days[row * 7 + col], today, recertStart),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayCell(DateTime date, DateTime today, DateTime? recertStart) {
    final zone = _zoneOf(date);
    final inEpisode = zone != ScheduleZone.outside;
    final dayEvents =
        (inEpisode ? events[_dateKey(date)] : null) ?? const <CalEvent>[];
    return _DayCell(
      date: date,
      isMuted: !inEpisode,
      isToday: DateUtils.isSameDay(date, today),
      isSelected: DateUtils.isSameDay(date, selected),
      milestones: [
        ...dayEvents.where((event) => event.isMilestone),
        if (recertStart != null && DateUtils.isSameDay(date, recertStart))
          const CalEvent('Recert Window Starts', _calendarBlue, isMilestone: true),
      ],
      // Every visit of the day, weekends too (the design has a Saturday visit).
      visits: dayEvents.where((event) => !event.isMilestone).toList(),
      zoneColor: scheduleZoneColors[zone]!,
      onTap: () => onDateTap(date),
    );
  }
}

// ─── Day Cell ─────────────────────────────────────────────────────────────────
class _DayCell extends StatelessWidget {
  final DateTime date;
  final bool isMuted;
  final bool isToday;
  final bool isSelected;
  final List<CalEvent> milestones;
  final List<CalEvent> visits;
  final Color zoneColor;
  final VoidCallback onTap;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  const _DayCell({
    required this.date,
    required this.isMuted,
    required this.isToday,
    required this.isSelected,
    required this.milestones,
    required this.visits,
    required this.zoneColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const visibleVisitCount = 2;
    final hasMore = visits.length > visibleVisitCount;
    final dateLabel =
        date.day == 1 ? '${_months[date.month - 1]} 1' : '${date.day}';

    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        color: zoneColor,
        foregroundDecoration: isSelected
            ? BoxDecoration(border: Border.all(color: _calendarBlue))
            : null,
        child: Stack(
          children: [
            Positioned(
              top: 12,
              left: milestones.isEmpty ? 16 : 12,
              right: 10,
              child: Row(
                children: [
                  if (isToday)
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _calendarBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${date.day}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: isMuted
                              ? const Color(0xFFBDBDBD)
                              : const Color(0xFF222222),
                        ),
                      ),
                    ),
                  if (milestones.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final marker in milestones)
                            Tooltip(
                              message: marker.label,
                              child: Text(
                                marker.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: marker.color,
                                  fontSize: 9,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (visits.isNotEmpty)
              Positioned(
                left: 12,
                right: 10,
                bottom: hasMore ? 5 : 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final visit in visits.take(visibleVisitCount))
                      _EvtLabel(visit),
                    if (hasMore)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Tooltip(
                          message: visits
                              .skip(visibleVisitCount)
                              .map((visit) => visit.waitingForSignature
                                  ? '${visit.label} (waiting for signature)'
                                  : visit.label)
                              .join('\n'),
                          child: const Text(
                            'More',
                            style: TextStyle(
                              color: _calendarBlue,
                              fontSize: 9,
                              height: 1,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Event Label ──────────────────────────────────────────────────────────────
class _EvtLabel extends StatelessWidget {
  final CalEvent e;
  const _EvtLabel(this.e);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              e.label,
              style: TextStyle(
                fontSize: 11,
                height: 1.1,
                color: e.color,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (e.hasCheck) ...[
            const SizedBox(width: 4),
            const Icon(Icons.check, size: 10, color: _calendarCheck),
          ],
          if (e.waitingForSignature) ...[
            const SizedBox(width: 3),
            const Tooltip(
              message: waitingForSignatureHelp,
              child: Icon(Icons.hourglass_top,
                  size: 10, color: waitingForSignatureColor),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Daily Visit List (right panel) ──────────────────────────────────────────
class _DailyVisitList extends StatelessWidget {
  final Stream<List<PatientDailyVisitData>> stream;
  const _DailyVisitList({required this.stream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PatientDailyVisitData>>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: Text(
              'Tap a date to view visits',
              style: TextStyle(fontSize: 13, color: Color(0xFFAAAAAA)),
            ),
          );
        }
        if (snapshot.data!.isEmpty) {
          return Center(
            child: Text(
              'No visits on this date!',
              style: AllNoDataAvailable.customTextStyle(context),
            ),
          );
        }
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ListView.separated(
            padding:
            const EdgeInsets.only(right: 5),
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (_, i) =>
                ScheduleVisitCard(visit: snapshot.data![i]),
          ),
        );
      },
    );
  }
}

// ─── Visit Card ───────────────────────────────────────────────────────────────
@visibleForTesting
class ScheduleVisitCard extends StatelessWidget {
  final PatientDailyVisitData visit;
  const ScheduleVisitCard({super.key, required this.visit});

  @override
  Widget build(BuildContext context) {
    // parse discipline color
    Color disciplineColor = const Color(0xFF2E7D32);
    try {
      disciplineColor = Color(int.parse(
          visit.discipline.color.replaceFirst('#', '0xFF')));
    } catch (_) {}

    // initials from clinician name
    final parts = visit.clinician.name.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : parts.first.isEmpty
            ? '-'
            : parts.first[0].toUpperCase();

    // Tap → Visit Details over the chart; Back returns here.
    return Material(
      color: Colors.white,
      child: InkWell(
      key: ValueKey('schedule-visit-${visit.visitId}'),
      onTap: visit.visitId > 0
          ? () => context
              .read<EMRNavigationController>()
              .openChartVisit(visit.visitId)
          : null,
      child: Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          bottom:
          BorderSide(color: Color(0xFFEEEEEE), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Avatar
          visit.waitingForSignature
              ? const WaitingForSignatureIcon(radius: 22)
              : visit.clinician.imgUrl != null
              ? CircleAvatar(
            radius: 22,
            backgroundColor: Colors.transparent,
            child: EmrFadeInImage(
              url: visit.clinician.imgUrl!,
              size: 44,
              error: const SizedBox(width: 44, height: 44),
            ),
          )
              : CircleAvatar(
            radius: 22,
            backgroundColor: disciplineColor,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Name + icons
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  visit.clinician.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: visit.waitingForSignature
                        ? waitingForSignatureColor
                        : const Color(0xFF212121),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                // Nobody to contact yet.
                if (!visit.waitingForSignature)
                  Image.asset("images/sm/contact_icon.png", height: 30, width: 30,)
              ],
            ),
          ),

          // Visit type
          Expanded(
            flex: 2,
            child: Text(
              visit.visitTypeName,
              textAlign: TextAlign.start,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF757575),
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          // Discipline badge
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: disciplineColor,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: Text(
              visit.discipline.abbreviation,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Time
          Expanded(
            flex: 3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time_rounded,
                    size: 11, color: ColorManager.blueprime),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    '${visit.timeFrom}-${visit.timeTo}',
                    style: TextStyle(
                      fontSize: 11,
                      color: ColorManager.blueprime,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Status badge
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: visit.status.toLowerCase() == 'completed'
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFE65100),
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: const Text(
              "A",
              style: TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}
