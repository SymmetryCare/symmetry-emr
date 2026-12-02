import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/visit_details_screen.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_calender_screen.dart';
import 'package:provider/provider.dart';

/// ── HOLIDAY STYLE CONSTANTS ────────────────────────────────────────────────
class HolidayStyle {
  static const Color border = Color(0xFFD32F2F);
  static const Color text = Color(0xFFD32F2F);
  static const Color cellBg = Color(0xFFFFF0F0);
  static const Color cellHoverBg = Color(0xFFFFE1E1);
  static const Color chipBg = Color(0xFFFDECEC);
  static const double borderWidth = 1.6;
}

const List<String> kFullMonthNames = [
  '', 'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

class CalendarView extends StatefulWidget {
  final List<ClinicianCalendarVisitData> visits;

  /// Keeps the shown date and Week/Month choice across Calendar <-> Map.
  final EmrCalendarNav? nav;

  /// The range now on screen (a week or a month), so the screen can load the
  /// visits for it (once; loaded months are kept).
  final void Function(DateTime from, DateTime to)? onRangeChanged;

  const CalendarView({super.key, required this.visits, this.nav, this.onRangeChanged});
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  final ScrollController _horizontalScrollController = ScrollController();
  ScrollController? _weekScroll;
  bool _isMonth = false;
  DateTime _currentDate = DateTime.now();

  static const double _hourHeight = 96.0;
  static const double _headerHeight = 60.0;
  static const int _startHour = 0;

  /// "yyyy-MM-dd" -> holiday
  Map<String, HolidayData> _holidayMap = {};

  @override
  void initState() {
    super.initState();
    _isMonth = widget.nav?.isMonth ?? false;
    _currentDate = widget.nav?.date ?? ClinicTime.now();
    _buildHolidayMap();
    // Open the week just above its first visit (7 AM when there is none), so
    // the visits are on screen without scrolling, like RIS.
    int? first;
    for (final v in widget.visits) {
      final t = ClinicTime.parse(v.visiteDateTimeFrom);
      if (t == null) continue;
      final m = t.hour * 60 + t.minute;
      if (first == null || m < first) first = m;
    }
    final minute = ((first ?? 7 * 60) - 30).clamp(0, 24 * 60 - 60);
    _weekScroll = ScrollController(initialScrollOffset: minute / 60.0 * _hourHeight);
  }

  String? _lastRange;

  /// Tells the screen which visits are needed, whenever the week or month on
  /// screen changes (prev/next, Week/Month toggle).
  void _notifyRange() {
    widget.nav
      ?..date = _currentDate
      ..isMonth = _isMonth;
    final cb = widget.onRangeChanged;
    if (cb == null) return;
    final DateTime from;
    final DateTime to;
    if (_isMonth) {
      from = DateTime(_currentDate.year, _currentDate.month, 1);
      to = DateTime(_currentDate.year, _currentDate.month + 1, 0);
    } else {
      final ws = _weekStart;
      from = DateTime(ws.year, ws.month, ws.day);
      to = from.add(const Duration(days: 6));
    }
    final key = '$from|$to';
    if (key == _lastRange) return;
    _lastRange = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cb(from, to);
    });
  }

  @override
  void didUpdateWidget(covariant CalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visits != widget.visits) {
      _buildHolidayMap();
    }
  }

  @override
  void dispose() {
    _weekScroll?.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  /// Holidays sit at the response root, so every visit of a month carries
  /// that month's list; the visits shown may span several months.
  void _buildHolidayMap() {
    final map = <String, HolidayData>{};
    for (final v in widget.visits) {
      for (final h in v.holidayList ?? const <HolidayData>[]) {
        map[h.date] = h;
      }
    }
    _holidayMap = map;
  }

  String _dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  HolidayData? _holidayFor(DateTime day) => _holidayMap[_dateKey(day)];

  HolidayData? _holidayForDayOfCurrentMonth(int day) =>
      _holidayFor(DateTime(_currentDate.year, _currentDate.month, day));

  /// Holidays inside the month currently on screen, sorted by date.
  List<HolidayData> get _holidaysThisMonth {
    return _holidayMap.values.where((h) {
      final d = DateTime.tryParse(h.date);
      return d != null &&
          d.year == _currentDate.year &&
          d.month == _currentDate.month;
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Holidays inside the week currently on screen, sorted by date.
  List<HolidayData> get _holidaysThisWeek {
    final start = DateTime(_weekStart.year, _weekStart.month, _weekStart.day);
    final end = start.add(const Duration(days: 7));
    return _holidayMap.values.where((h) {
      final d = DateTime.tryParse(h.date);
      if (d == null) return false;
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(start) && day.isBefore(end);
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  void _openVisitDetails(int visitId) {
    context.read<EMRNavigationController>().passVisitId(id: visitId);
    context.read<EMRNavigationController>().openVisit();
  }

  DateTime get _weekStart =>
      _currentDate.subtract(Duration(days: _currentDate.weekday % 7));

  String get _weekLabel {
    final s = _weekStart;
    final e = s.add(const Duration(days: 6));
    return '${s.day}–${e.day} ${_mName(s.month)} ${s.year}';
  }

  String get _monthLabel => '${_mName(_currentDate.month)} ${_currentDate.year}';

  /// Formats an hour (0-23) as a 12-hour clock label, handling the
  /// midnight/noon edge cases correctly now that the grid covers 24 hrs.
  String _hourLabel(int h) {
    final displayHour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final ampm = h < 12 ? 'AM' : 'PM';
    return '$displayHour$ampm';
  }

  String _mName(int m) => const [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ][m];

  int get _daysInMonth =>
      DateTime(_currentDate.year, _currentDate.month + 1, 0).day;

  int get _monthStartWeekday =>
      DateTime(_currentDate.year, _currentDate.month, 1).weekday % 7;

  void _prev() => setState(() {
    _currentDate = _isMonth
        ? DateTime(_currentDate.year, _currentDate.month - 1, 1)
        : _currentDate.subtract(const Duration(days: 7));
  });

  void _next() => setState(() {
    _currentDate = _isMonth
        ? DateTime(_currentDate.year, _currentDate.month + 1, 1)
        : _currentDate.add(const Duration(days: 7));
  });

  List<ClinicianCalendarVisitData> _visitsForDate(DateTime date) {
    return widget.visits.where((v) {
      if (v.visiteDateTimeFrom == null || v.visiteDateTimeFrom!.isEmpty) {
        return false;
      }
      try {
        final dt = ClinicTime.parse(v.visiteDateTimeFrom!)!;
        return dt.year == date.year &&
            dt.month == date.month &&
            dt.day == date.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  int _visitCountForDay(int day) {
    final date = DateTime(_currentDate.year, _currentDate.month, day);
    return _visitsForDate(date).length;
  }

  /// Real first-day → last-day range of the month currently on screen,
  /// e.g. "08/01/2026 – 08/31/2026". Previously this was a hardcoded,
  /// incorrect "$m/15/$y – $m/17/$y" placeholder.
  String get _monthRangeLabel {
    final firstDay = DateTime(_currentDate.year, _currentDate.month, 1);
    final lastDay = DateTime(_currentDate.year, _currentDate.month + 1, 0);

    String fmt(DateTime d) =>
        '${d.month.toString().padLeft(2, '0')}/'
            '${d.day.toString().padLeft(2, '0')}/'
            '${d.year}';

    return '${fmt(firstDay)} – ${fmt(lastDay)}';
  }

  @override
  Widget build(BuildContext context) {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final hours = List.generate(24, (i) => i + _startHour);
    final ws = _weekStart;
    final now = ClinicTime.now();
    _notifyRange();

    final List<int?> monthCells = [
      ...List.filled(_monthStartWeekday, null),
      ...List.generate(_daysInMonth, (i) => i + 1),
      ...List.filled((7 - ((_monthStartWeekday + _daysInMonth) % 7)) % 7, null),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      const double minContentWidth = 1200;
      final double contentWidth = constraints.maxWidth > minContentWidth
          ? constraints.maxWidth
          : minContentWidth;
      return CustomScrollbar(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: SizedBox(
              width: contentWidth,
              height: constraints.maxHeight,
              child: Column(children: [
                // ── Controls Row ─────────────────────────────────────────
                Padding(
                  padding:
                  const EdgeInsets.only(left: AppSizeConst.A40,right: AppSize.s35, top: AppPadding.p8, bottom: AppPadding.p8),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                EmrDateNav(
                                  label: _isMonth ? _monthLabel : _weekLabel,
                                  onPrev: _prev,
                                  onNext: _next,
                                ),
                                const SizedBox(width: 10),
                                EmrTodayButton(
                                    onPressed: () => setState(() => _currentDate = ClinicTime.now())),
                                const SizedBox(width: 16),
                                const Flexible(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: EmrStatusLegend(),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                EmrSegmented(
                                  options: const ['Week', 'Month'],
                                  value: _isMonth ? 'Month' : 'Week',
                                  onChanged: (v) => setState(() => _isMonth = v == 'Month'),
                                ),
                              ]),
                        ),
                        Expanded(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: !_isMonth
                                ? const SizedBox()
                                : Text(_monthRangeLabel,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600)),
                          ),
                        ),
                      ]),
                ),

                // ── Grid ─────────────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: AppSizeConst.A40,right: 30),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: _isMonth
                                ? _buildMonthGrid(days, now, monthCells)
                                : _buildWeekGrid(days, hours, ws, now),
                          ),
                          if (_isMonth)
                            Expanded(flex: 2, child: _buildMonthList()),
                        ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    });
  }

  // ── HOLIDAY LEGEND ───────────────────────────────────────────────────────
  /// Shared by the month and week views — just pass the relevant holidays.
  Widget _buildHolidayLegend(List<HolidayData> holidays) {
    if (holidays.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Wrap(
        alignment: WrapAlignment.start,
        spacing: 12,
        runSpacing: 10,
        children: holidays.map((h) {
          final d = DateTime.tryParse(h.date);
          final label = d == null
              ? h.date
              : '${d.day.toString().padLeft(2, '0')} ${kFullMonthNames[d.month]}';

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: HolidayStyle.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: HolidayStyle.border,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  h.holidayName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 24),
                Text(
                  label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── WEEK GRID ────────────────────────────────────────────────────────────
  Widget _buildWeekGrid(
      List<String> days, List<int> hours, DateTime ws, DateTime now) {
    return Column(
      children: [
        Expanded(
          child: ScrollConfiguration(
            behavior:
            ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: _weekScroll,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // hour gutter
                    SizedBox(
                      width: 40,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const SizedBox(height: _headerHeight),
                            ...hours.map((h) => SizedBox(
                              height: _hourHeight,
                              child: Padding(
                                padding:
                                const EdgeInsets.only(right: 6, top: 2),
                                child: Text(
                                  _hourLabel(h),
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey),
                                ),
                              ),
                            )),
                          ]),
                    ),
                    Expanded(
                      child: Column(children: [
                        // ── day headers ──────────────────────────────────
                        Row(
                          children: List.generate(7, (i) {
                            final d = ws.add(Duration(days: i));
                            final isToday = d.year == now.year &&
                                d.month == now.month &&
                                d.day == now.day;
                            final holiday = _holidayFor(d);
                            final isHoliday = holiday != null;

                            return Expanded(
                              child: Tooltip(
                                message: isHoliday ? holiday.holidayName : '',
                                child: Container(
                                  height: _headerHeight,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isHoliday
                                        ? HolidayStyle.cellBg
                                        : Colors.blue.shade50,
                                    border: isHoliday
                                        ? Border.all(
                                        color: HolidayStyle.border,
                                        width: 1)
                                        : null,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // weekday name — red when it's a holiday
                                      Text(
                                        days[i],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isHoliday
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isHoliday
                                              ? HolidayStyle.text
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isToday
                                              ? ColorManager.blueprime
                                              : Colors.transparent,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text('${d.day}',
                                            style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: isHoliday
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                                color: isToday
                                                    ? Colors.white
                                                    : (isHoliday
                                                    ? HolidayStyle.text
                                                    : Colors
                                                    .grey.shade600))),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),

                        // ── hour columns ─────────────────────────────────
                        SizedBox(
                          height: _hourHeight * hours.length,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(7, (col) {
                              final colDate = ws.add(Duration(days: col));
                              final dayVisits = _visitsForDate(colDate);
                              final isHolidayCol = _holidayFor(colDate) != null;

                              return Expanded(
                                child: Stack(children: [
                                  Column(
                                    children: hours
                                        .map((_) => Container(
                                      height: _hourHeight,
                                      decoration: BoxDecoration(
                                        color: isHolidayCol
                                            ? HolidayStyle.cellBg
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: const Color(0xFFE0E0E0),
                                          width: 0.8,
                                        ),
                                      ),
                                    ))
                                        .toList(),
                                  ),
                                  Positioned.fill(child: _buildDayEvents(dayVisits)),
                                ]),
                              );
                            }),
                          ),
                        ),
                      ]),
                    ),
                  ]),
            ),
          ),
        ),
        // ── Holiday names + dates for the visible week ────────────────────
        _buildHolidayLegend(_holidaysThisWeek),
      ],
    );
  }

  /// One day's visits as RIS-style cards at their time; visits that overlap
  /// share the width side by side instead of covering each other.
  Widget _buildDayEvents(List<ClinicianCalendarVisitData> visits) {
    final items = <_PlacedVisit>[];
    for (final v in visits) {
      final start = ClinicTime.parse(v.visiteDateTimeFrom);
      if (start == null) continue;
      var end = ClinicTime.parse(v.visitDateTimeTo) ?? start.add(const Duration(hours: 1));
      if (!end.isAfter(start)) end = start.add(const Duration(minutes: 30));
      final top = (start.hour * 60 + start.minute) / 60.0 * _hourHeight;
      final height = ((end.difference(start).inMinutes) / 60.0 * _hourHeight - 3).clamp(48.0, 100000.0);
      items.add(_PlacedVisit(v, top, top + height));
    }
    items.sort((a, b) => a.top.compareTo(b.top));
    // Lanes: a visit goes in the first lane free at its start; a cluster is a
    // run of visits that overlap, and its lanes split the width.
    var cluster = <_PlacedVisit>[];
    final laneEnds = <double>[];
    void close() {
      for (final p in cluster) {
        p.lanes = laneEnds.length;
      }
      cluster = [];
      laneEnds.clear();
    }

    for (final p in items) {
      if (laneEnds.isNotEmpty && p.top >= laneEnds.reduce((a, b) => a > b ? a : b)) close();
      var lane = laneEnds.indexWhere((e) => e <= p.top);
      if (lane < 0) {
        laneEnds.add(p.bottom);
        lane = laneEnds.length - 1;
      } else {
        laneEnds[lane] = p.bottom;
      }
      p.lane = lane;
      cluster.add(p);
    }
    close();

    return LayoutBuilder(builder: (context, box) {
      return Stack(children: [
        for (final p in items)
          Positioned(
            top: p.top + 1,
            height: p.bottom - p.top,
            left: box.maxWidth * p.lane / p.lanes + 2,
            width: box.maxWidth / p.lanes - 4,
            child: InkWell(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              onTap: () => _openVisitDetails(p.visit.visitId!),
              child: _WeekApptCard(visit: p.visit, height: p.bottom - p.top),
            ),
          ),
      ]);
    });
  }

  // ── MONTH GRID ───────────────────────────────────────────────────────────
  Widget _buildMonthGrid(
      List<String> days, DateTime now, List<int?> monthCells) {
    const Color greenBg = Color(0xFFEEF7EE);

    final prevMonth = DateTime(_currentDate.year, _currentDate.month - 1);
    final daysInPrev = DateTime(_currentDate.year, _currentDate.month, 0).day;
    final nextMonth = DateTime(_currentDate.year, _currentDate.month + 1);
    final totalLeading = _monthStartWeekday;
    final totalCurrent = _daysInMonth;

    return Column(children: [
      Row(
        children: days
            .map((d) => Expanded(
          child: Container(
            height: 36,
            alignment: Alignment.center,
            color: Colors.blue.shade50,
            child: Text(d,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700)),
          ),
        ))
            .toList(),
      ),
      const SizedBox(height: 4),
      Expanded(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cellWidth = constraints.maxWidth / 7;
              final cellHeight = cellWidth / 1.1;

              final rows = <List<int?>>[];
              for (var i = 0; i < monthCells.length; i += 7) {
                rows.add(
                    monthCells.sublist(i, (i + 7).clamp(0, monthCells.length)));
              }

              return ListView.separated(
                physics: const ClampingScrollPhysics(),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (_, rowIndex) {
                  final rowCells = rows[rowIndex];
                  return Row(
                    children: List.generate(rowCells.length, (col) {
                      final day = rowCells[col];
                      final globalIndex = rowIndex * 7 + col;

                      // ── OVERFLOW CELL (prev / next month) ────────────
                      if (day == null) {
                        final isLeading = globalIndex < totalLeading;
                        final DateTime overflowDate;
                        if (isLeading) {
                          final d = daysInPrev - totalLeading + globalIndex + 1;
                          overflowDate =
                              DateTime(prevMonth.year, prevMonth.month, d);
                        } else {
                          final d =
                              globalIndex - totalLeading - totalCurrent + 1;
                          overflowDate =
                              DateTime(nextMonth.year, nextMonth.month, d);
                        }

                        final overflowHoliday = _holidayFor(overflowDate);
                        final isFirstOfMonth = overflowDate.day == 1;
                        final monthAbbr = [
                          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                        ][overflowDate.month - 1];

                        return SizedBox(
                          width: cellWidth,
                          height: cellHeight,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: overflowHoliday != null
                                  ? Border.all(
                                  color:
                                  HolidayStyle.border.withOpacity(0.35),
                                  width: 1)
                                  : Border.all(color: const Color(0xFFEEEEEE)),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isFirstOfMonth) ...[
                                      Text(
                                        monthAbbr,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black26,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                    ],
                                    const SizedBox(width: 5),
                                    Text(
                                      '${overflowDate.day}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black26,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      // ── CURRENT MONTH CELL ───────────────────────────
                      final isToday = _currentDate.year == now.year &&
                          _currentDate.month == now.month &&
                          day == now.day;
                      final isWeekend = col == 0 || col == 6;
                      final holiday = _holidayForDayOfCurrentMonth(day);
                      final isHoliday = holiday != null;
                      // Only weekdays are counted for visits (business rule
                      // preserved). If there's no visit data for the day,
                      // the cell stays blank/white — colors only appear
                      // when there's an actual holiday or actual visits.
                      final visits = isWeekend ? null : _visitCountForDay(day);
                      final hasVisits = visits != null && visits > 0;
                      final bg = isHoliday
                          ? HolidayStyle.cellBg
                          : hasVisits
                          ? greenBg
                          : Colors.white;
                      const visitColor = Color(0xFF4CAF50);

                      return SizedBox(
                        width: cellWidth,
                        height: cellHeight,
                        child: _MonthGridCell(
                          day: day,
                          month: _currentDate.month,
                          isToday: isToday,
                          hasVisits: hasVisits,
                          visits: visits,
                          bg: bg,
                          visitColor: visitColor,
                          holiday: holiday,
                        ),
                      );
                    }),
                  );
                },
              );
            },
          ),
        ),
      ),
      // ── Holiday names + dates for the visible month ────────────────────
      _buildHolidayLegend(_holidaysThisMonth),
    ]);
  }

  // ── MONTH LIST ───────────────────────────────────────────────────────────
  Widget _buildMonthList() {
    final monthVisits = widget.visits.where((v) {
      if (v.visiteDateTimeFrom == null || v.visiteDateTimeFrom!.isEmpty) {
        return false;
      }
      try {
        final dt = ClinicTime.parse(v.visiteDateTimeFrom!)!;
        return dt.year == _currentDate.year && dt.month == _currentDate.month;
      } catch (_) {
        return false;
      }
    }).toList();

    return monthVisits.isEmpty
        ? Center(
        child: Text('No appointments!',
            style: AllNoDataAvailable.customTextStyle(context)))
        : ScrollConfiguration(
      behavior: ScrollBehavior().copyWith(scrollbars: false),
          child: ListView(
                padding: const EdgeInsets.only(left:10,bottom: 8),
                children:
                monthVisits.map((v) => _MonthListCard(visit: v)).toList(),
              ),
        );
  }
}

// ── Month Grid Cell ──────────────────────────────────────────────────────────
class _MonthGridCell extends StatefulWidget {
  final int day;
  final int month;
  final bool isToday;
  final bool hasVisits;
  final int? visits;
  final Color bg;
  final Color visitColor;
  final HolidayData? holiday;

  const _MonthGridCell({
    required this.day,
    required this.month,
    required this.isToday,
    required this.hasVisits,
    required this.visits,
    required this.bg,
    required this.visitColor,
    this.holiday,
  });

  bool get isHoliday => holiday != null;

  @override
  State<_MonthGridCell> createState() => _MonthGridCellState();
}

class _MonthGridCellState extends State<_MonthGridCell> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      // holiday cells and cells with visits hover; empty/blank cells don't
      onEnter: (_) {
        if (widget.hasVisits || widget.isHoliday) {
          setState(() => _hovered = true);
        }
      },
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: _hovered
              ? (widget.isHoliday
              ? HolidayStyle.cellHoverBg
              : const Color(0xFFF5F0FF))
              : widget.bg,
          border: _hovered
              ? Border(
            left: BorderSide(
              color: widget.isHoliday
                  ? HolidayStyle.border
                  : const Color(0xFF7C3AED),
              width: 3,
            ),
          )
              : widget.isHoliday
              ? Border.all(
              color: HolidayStyle.border,
              width: HolidayStyle.borderWidth)
              : Border.all(color: const Color(0xFFE0E0E0), width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: _hovered
            ? (widget.isHoliday ? _buildHolidayHovered() : _buildHovered())
            : _buildNormal(),
      ),
    );
  }

  Widget _buildNormal() {
    final isHoliday = widget.isHoliday;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.day == 1) ...[
              const SizedBox(width: 5),
              Text(
                _monthAbbr(widget.month),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isHoliday ? HolidayStyle.text : Colors.black87,
                ),
              ),
              const SizedBox(width: 3),
            ],
            const SizedBox(width: 5),
            widget.isToday
                ? Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                  color: ColorManager.blueprime,
                  shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text('${widget.day}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            )
                : Text('${widget.day}',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                    isHoliday ? FontWeight.w700 : FontWeight.w600,
                    color: isHoliday
                        ? HolidayStyle.text
                        : Colors.grey.shade700)),
          ],
        ),
        const Spacer(),

        // Holiday name inside the cell
        if (isHoliday)
          Row(
            children: [
              const Spacer(),
              Flexible(
                child: Text(
                  widget.holiday!.holidayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: HolidayStyle.text,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),

        // Visit count box — only rendered when this specific day actually
        // has visit data. No visits & no holiday => cell stays blank.
        if (!isHoliday && widget.hasVisits)
          Row(
            children: [
              const Spacer(),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Total Visits ',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600),
                    ),
                    TextSpan(
                      text: widget.visits.toString().padLeft(2, '0'),
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4CAF50)),
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        const SizedBox(height: 2),
      ],
    );
  }

  String _monthAbbr(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[(month - 1).clamp(0, 11)];
  }

  // ── hover content for a HOLIDAY cell ───────────────────────────────────
  Widget _buildHolidayHovered() {
    final h = widget.holiday!;
    final d = DateTime.tryParse(h.date);
    final dateLabel = d == null
        ? h.date
        : '${d.day.toString().padLeft(2, '0')} ${kFullMonthNames[d.month]}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 2),
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                  color: HolidayStyle.border, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            const Text('Holiday',
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: HolidayStyle.text)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          h.holidayName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: HolidayStyle.text),
        ),
        const SizedBox(height: 3),
        Text(
          dateLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600),
        ),
        if (widget.hasVisits) ...[
          const SizedBox(height: 4),
          Text(
            'Total Visits ${widget.visits.toString().padLeft(2, '0')}',
            style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4CAF50)),
          ),
        ],
      ],
    );
  }

  // ── hover content for a NORMAL cell (only ever shown when hasVisits) ──
  Widget _buildHovered() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        if (widget.visits != null)
          Text(
            'Pending Visits ${widget.visits.toString().padLeft(2, '0')}',
            style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5B21B6)),
            overflow: TextOverflow.ellipsis,
          ),
        const SizedBox(height: 3),
        const Text('SOC Visits',
            style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5B21B6)),
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3),
        const Text('Recent Visit',
            style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5B21B6)),
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

// ── Week Appointment Card ────────────────────────────────────────────────────
///
/// Redesigned so that even very short visits ALWAYS render a real card with
/// the visit type ("SOC") and — as height allows — the patient name and
/// remaining details stacked underneath, instead of collapsing into a blank
/// colored bar with no readable text.
class _PlacedVisit {
  final ClinicianCalendarVisitData visit;
  final double top;
  final double bottom;
  int lane = 0;
  int lanes = 1;
  _PlacedVisit(this.visit, this.top, this.bottom);
}

/// A visit in the week grid, RIS style: a white card with a bar and dot in
/// the status colour, the patient, the time range and the visit type.
class _WeekApptCard extends StatelessWidget {
  final ClinicianCalendarVisitData visit;
  final double height;
  const _WeekApptCard({required this.visit, required this.height});

  String _fmt(DateTime dt) => ClinicTime.time12(dt);

  @override
  Widget build(BuildContext context) {
    final type = visit.visitTypeName ?? '';
    final look = emrStatusLook(emrVisitStatus(
        completed: visit.isVisitCompleted == true,
        missed: visit.isVisitMissed == true,
        onWay: visit.onWay == true));
    final start = ClinicTime.parse(visit.visiteDateTimeFrom);
    final end = ClinicTime.parse(visit.visitDateTimeTo);
    final timeLabel = (start != null && end != null) ? '${_fmt(start)} – ${_fmt(end)}' : '';
    final name = visit.patientName ?? '';

    final roomy = height >= 64;
    return Tooltip(
      message: [
        name,
        if (timeLabel.isNotEmpty) timeLabel,
        if (type.isNotEmpty) type,
        look.label,
      ].join('\n'),
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: look.color.withValues(alpha: .35)),
          boxShadow: const [BoxShadow(color: Color(0x14101828), blurRadius: 3, offset: Offset(0, 1))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: look.color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
              child: ClipRect(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (roomy) ...[
                      EmrAvatar(url: visit.patientImgUrl, name: name, radius: 9, color: look.color),
                      const SizedBox(width: 5),
                    ],
                    Expanded(
                      child: Text(name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(12.5, FontWeight.w700)),
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: look.color, shape: BoxShape.circle),
                    ),
                  ]),
                  if (timeLabel.isNotEmpty)
                    Text(timeLabel,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(11, FontWeight.w500, EmrC.ink3)),
                  if (type.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: apptAccent(type), borderRadius: BorderRadius.circular(4)),
                        child: Text(type, style: emrT(10, FontWeight.w700, Colors.white)),
                      ),
                      if (roomy && (visit.primaryDiagnosis ?? '').isNotEmpty) ...[
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(visit.primaryDiagnosis!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: emrT(11, FontWeight.w500, EmrC.ink2)),
                        ),
                      ],
                    ]),
                  ],
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Month List Card ──────────────────────────────────────────────────────────
class _MonthListCard extends StatefulWidget {
  final ClinicianCalendarVisitData visit;
  const _MonthListCard({required this.visit});

  @override
  State<_MonthListCard> createState() => _MonthListCardState();
}

class _MonthListCardState extends State<_MonthListCard> {
  bool _showNote = false;

  String _fmt(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $ampm';
  }

  String _initials(String name) {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    final type = v.visitTypeName ?? '';
    final name = v.patientName ?? '';
    final look = emrStatusLook(emrVisitStatus(
        completed: v.isVisitCompleted == true, missed: v.isVisitMissed == true, onWay: v.onWay == true));
    final startDt = ClinicTime.parse(v.visiteDateTimeFrom);
    final endDt = ClinicTime.parse(v.visitDateTimeTo);
    final date = startDt == null
        ? '--'
        : '${startDt.month.toString().padLeft(2, '0')}-${startDt.day.toString().padLeft(2, '0')}-${startDt.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: emrRowCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: look.color),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Center(child: EmrAvatar(url: v.patientImgUrl, name: name, radius: 20, color: look.color)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(13, FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(v.primaryDiagnosis ?? '--',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
                  if ((v.distance ?? '').isNotEmpty)
                    Text(v.distance!, maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
                  const SizedBox(height: 4),
                  Row(children: [
                    if (type.isNotEmpty) EmrChip(type, apptAccent(type)),
                    if (type.isNotEmpty) const SizedBox(width: 5),
                    EmrChip(look.label, look.color),
                  ]),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(date, style: emrT(12, FontWeight.w600, EmrC.brand)),
                const SizedBox(height: 6),
                if (startDt != null && endDt != null)
                  Text('${_fmt(startDt)} - ${_fmt(endDt)}', style: emrT(11.5, FontWeight.w500, EmrC.ink2)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildNoteView(Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Note :',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFBF360C))),
          ]),
          const SizedBox(height: 6),
          Text('No Note here!',
              style: AllNoDataAvailable.customTextStyle(context)),
        ],
      ),
    );
  }
}