import 'dart:async';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/clinical_calender_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_calender_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_clinician_calendar/calender_visit_details_popup.dart';

// ─── Packed visit helper (column assignment for overlapping visits) ─────────

class _PackedVisit {
  final ClinicianCalendarVisitData visit;
  final int column;
  final int totalColumns;
  _PackedVisit(this.visit, this.column, this.totalColumns);
}

// ─── Main Screen ──────────────────────────────────────────────────────────────

class ClinicalClinicianCalendarHomeScreen extends StatefulWidget {
  const ClinicalClinicianCalendarHomeScreen({super.key});

  @override
  State<ClinicalClinicianCalendarHomeScreen> createState() =>
      _ClinicalClinicianCalendarHomeScreenState();
}

class _ClinicalClinicianCalendarHomeScreenState
    extends State<ClinicalClinicianCalendarHomeScreen> {
  // ─── State ────────────────────────────────────────────────────────────────
  final _stream = StreamController<ClinicianCalendarData?>();
  final ScrollController _horizontalScrollController = ScrollController();
  bool _isWeeklyView = true;
  bool _viewPTO = false;
  bool _isLoading = false;
  DateTime _currentDate = DateTime.now();

  // Sentinel id used to bucket visits with no assigned clinician
  static const int _unassignedId = -1;

  static const double _navHeight = 34;
  // Fixed width for the date-label pill so the left/right arrows never
  // shift position when the label text length changes (e.g. week range
  // vs month/year, or short vs month-spanning week ranges).
  static const double _navLabelWidth = 210;

  final Set<int> _activeEmployeeIds = {};
  final Map<int, String> _clinicianNameMap = {};
  final Map<int, String> _clinicianColorMap = {};

  final TextEditingController _searchController = TextEditingController();

  // ─── Search handler ───────────────────────────────────────────────────────

  void _onSearchChanged(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _activeEmployeeIds
          ..clear()
          ..addAll(_clinicianNameMap.keys);
      } else {
        _activeEmployeeIds.clear();
        for (final entry in _clinicianNameMap.entries) {
          if (entry.value.toLowerCase().contains(q)) {
            _activeEmployeeIds.add(entry.key);
          }
        }
      }
    });
  }

  // ─── Date range helpers ───────────────────────────────────────────────────

  DateTime get _weekStart {
    final weekday = _currentDate.weekday % 7; // Sun=0 … Sat=6
    final d = _currentDate.subtract(Duration(days: weekday));
    return DateTime(d.year, d.month, d.day);
  }

  DateTime get _weekEnd {
    final start = _weekStart;
    return DateTime(start.year, start.month, start.day + 6);
  }

  DateTime get _monthStart =>
      DateTime(_currentDate.year, _currentDate.month, 1);

  DateTime get _monthEnd =>
      DateTime(_currentDate.year, _currentDate.month + 1, 0);

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')}';

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _stream.close();
    _searchController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  // ─── API load ─────────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final from = _isWeeklyView ? _weekStart : _monthStart;
      final to = _isWeeklyView ? _weekEnd : _monthEnd;

      final data =
      await getClinicianCalendar(context, _fmt(from), _fmt(to));

      if (data != null) {
        _clinicianNameMap.clear();
        _clinicianColorMap.clear();
        for (final v in data.visits) {
          // clinician can be null when a visit is unassigned - bucket
          // those under a sentinel id instead of crashing
          final c = v.clinician;
          final id = c?.employeeId ?? _unassignedId;
          _clinicianNameMap[id] = c?.name ?? 'Unassigned';
          _clinicianColorMap[id] = c?.employeeType?.color ?? '#9E9E9E';
        }
        if (_activeEmployeeIds.isEmpty) {
          _activeEmployeeIds.addAll(_clinicianNameMap.keys);
        }
      }

      setState(() => _isLoading = false);
      _stream.add(data);
    } catch (e) {
      print("Error $e");
      setState(() => _isLoading = false);
    }
  }


  // ─── Navigation ───────────────────────────────────────────────────────────

  void _navigate(int delta) {
    setState(() {
      if (_isWeeklyView) {
        _currentDate = _currentDate.add(Duration(days: 7 * delta));
      } else {
        final m = _currentDate.month + delta;
        _currentDate = DateTime(
          _currentDate.year + (m - 1) ~/ 12,
          ((m - 1) % 12) + 1,
          1,
        );
      }
    });
    _load();
  }

  void _goToToday() {
    setState(() => _currentDate = DateTime.now());
    _load();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  String get _headerLabel {
    return '${_monthNames[_currentDate.month - 1]} ${_currentDate.year}';
  }

  // Weekly nav label: "Aug 3 - 9, 2026" (or "Aug 31 - Sep 6, 2026" /
  // "Dec 29, 2025 - Jan 4, 2026" when the week spans a month/year boundary).
  String get _weekRangeLabel {
    final start = _weekStart;
    final end = _weekEnd;
    final startMonth = _monthNames[start.month - 1].substring(0, 3);
    final endMonth = _monthNames[end.month - 1].substring(0, 3);

    if (start.year != end.year) {
      return '$startMonth ${start.day}, ${start.year} - $endMonth ${end.day}, ${end.year}';
    }
    if (start.month != end.month) {
      return '$startMonth ${start.day} - $endMonth ${end.day}, ${end.year}';
    }
    return '$startMonth ${start.day} - ${end.day}, ${end.year}';
  }

  List<ClinicianCalendarVisitData> _visitsForDay(
      List<ClinicianCalendarVisitData> all, DateTime day) {
    return all.where((v) {
      final employeeId = v.clinician?.employeeId ?? _unassignedId;
      if (!_activeEmployeeIds.contains(employeeId)) return false;
      final dt = ClinicTime.parse(v.visiteDateTimeFrom);
      if (dt == null) return false;
      return dt.year == day.year &&
          dt.month == day.month &&
          dt.day == day.day;
    }).toList();
  }

  Color _visitBgColor(ClinicianCalendarVisitData v) {
    try {
      final hex =
      (v.clinician?.employeeType?.color ?? '#9E9E9E').replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16)).withOpacity(0.25);
    } catch (_) {
      return const Color(0xFFE3F0FF);
    }
  }

  Color _visitBorderColor(ClinicianCalendarVisitData v) {
    try {
      final hex =
      (v.clinician?.employeeType?.color ?? '#9E9E9E').replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF4A90E2);
    }
  }

  Color _visitTextColor(ClinicianCalendarVisitData v) {
    try {
      final hex =
      (v.clinician?.employeeType?.color ?? '#9E9E9E').replaceAll('#', '');
      final base = Color(int.parse('FF$hex', radix: 16));
      return Color.fromARGB(
        255,
        (base.red * 0.55).round(),
        (base.green * 0.55).round(),
        (base.blue * 0.55).round(),
      );
    } catch (_) {
      return const Color(0xFF185FA5);
    }
  }

  void _showVisitDetail(
      BuildContext context, ClinicianCalendarVisitData visit) {
    showDialog(
      context: context,
      barrierColor: Colors.black38,
      builder: (_) => VisitDetailPopup(visit: visit),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Tooltip text for hover — patient, time range, clinician
  String _visitTooltipText(ClinicianCalendarVisitData v) {
    final start = ClinicTime.parse(v.visiteDateTimeFrom);
    final end = ClinicTime.parse(v.visitDateTimeTo);
    final timeLabel = (start != null && end != null)
        ? '${_fmtTime(start)} - ${_fmtTime(end)}'
        : '';
    return '${v.patientName}\n$timeLabel\n${v.clinician?.name ?? 'Unassigned'}';
  }

  String _fmtTime(DateTime dt) {
    final h = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: StreamBuilder<ClinicianCalendarData?>(
        stream: _stream.stream,
        builder: (context, snapshot) {
          final allVisits = snapshot.data?.visits ?? [];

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
                    child: Padding(
                      padding: const EdgeInsets.only(
                          left: AppSizeConst.A40, right: AppSizeConst.A40, top: AppSizeConst.A20),
                      child: Column(
                        children: [
                          _buildTopBar(),
                          _buildFilterBar(),
                          if (_isLoading)
                            const LinearProgressIndicator(minHeight: 2)
                          else
                            const SizedBox(height: 2),
                          Expanded(
                            child: !snapshot.hasData && _isLoading
                                ? const Center(child: CircularProgressIndicator())
                                : _isWeeklyView
                                ? _buildWeeklyView(allVisits)
                                : _buildMonthlyView(allVisits),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          });
        },
      ),
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.only(top: 30, bottom: 8, left: 10),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CustomSearchFieldSM(
              searchController: _searchController,
              width: 300,
              onPressed: () => _onSearchChanged(_searchController.text)),

          if (!_isWeeklyView) ...[
            const SizedBox(width: 12),
            Row(
              children: [
                Checkbox(
                  splashRadius: 0,
                  focusColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  value: _viewPTO,
                  onChanged: (v) => setState(() => _viewPTO = v ?? false),
                  activeColor: ColorManager.blueprime,
                  side: BorderSide(color: ColorManager.blueprime),
                ),
                Text(
                  'View PTO',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.blueprime),
                ),
              ],
            ),
          ],
          const Spacer(),
          _buildNavGroup(),
          const Spacer(),
          _buildViewToggle(),
        ],
      ),
    );
  }

  // ── Nav group: left arrow — date label — right arrow (Today button removed) ──
  // Weekly view shows the selected week's start-to-end date range;
  // Monthly view keeps showing "Month Year".
  // The label sits in a fixed-width box so its text length changing
  // (e.g. "August 2026" vs "Aug 31 - Sep 6, 2026") never shifts the
  // arrows — this is what was causing the "shaking" on navigation.
  Widget _buildNavGroup() {
    final label = _isWeeklyView ? _weekRangeLabel : _headerLabel;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () => _navigate(-1),
          child: Container(
            width: 34,
            height: _navHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F7),
              borderRadius: BorderRadius.circular(8),
              border: const Border(right: BorderSide(color: Colors.white)),
            ),
            child: const Center(
                child: Icon(Icons.chevron_left,
                    size: 24, color: Color(0xFF555555))),
          ),
        ),
        Container(
          width: _navLabelWidth,
          height: _navHeight,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F7F7),
            border: Border.all(color: Colors.white),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: ColorManager.mediumgrey),
            ),
          ),
        ),
        InkWell(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () => _navigate(1),
          child: Container(
            width: 34,
            height: _navHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFFF7F7F7),
              border: const Border(right: BorderSide(color: Colors.white)),
            ),
            child: const Center(
                child: Icon(Icons.chevron_right,
                    size: 24, color: Color(0xFF555555))),
          ),
        ),
      ],
    );
  }

  Widget _buildViewToggle() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _toggleOption('Weekly', _isWeeklyView, () {
          setState(() => _isWeeklyView = true);
          _load();
        }),
        _toggleOption('Monthly', !_isWeeklyView, () {
          setState(() => _isWeeklyView = false);
          _load();
        }),
      ],
    );
  }

  Widget _toggleOption(String label, bool active, VoidCallback onTap) {
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFBF360C) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : ColorManager.mediumgrey,
          ),
        ),
      ),
    );
  }

  // ─── Filter Bar ───────────────────────────────────────────────────────────

  Widget _buildFilterBar() {
    if (_clinicianNameMap.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          Flexible(
            fit: FlexFit.loose,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _clinicianNameMap.entries.map((entry) {
                final id = entry.key;
                final name = entry.value;
                final isActive = _activeEmployeeIds.contains(id);
                final colorHex = (_clinicianColorMap[id] ?? '#E3F0FF')
                    .replaceAll('#', '');
                Color bg;
                Color textColor;
                try {
                  final base = Color(int.parse('FF$colorHex', radix: 16));
                  bg = isActive
                      ? base.withOpacity(0.2)
                      : const Color(0xFFF0F0F0);
                  textColor = isActive
                      ? Color.fromARGB(
                    255,
                    (base.red * 0.55).round(),
                    (base.green * 0.55).round(),
                    (base.blue * 0.55).round(),
                  )
                      : const Color(0xFFAAAAAA);
                } catch (_) {
                  bg = const Color(0xFFE3F0FF);
                  textColor = ColorManager.blueprime;
                }

                return InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  onTap: () => setState(() {
                    _searchController.clear();
                    if (isActive) {
                      _activeEmployeeIds.remove(id);
                    } else {
                      _activeEmployeeIds.add(id);
                    }
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(name, style: TextStyle(fontSize: 12, color: textColor)),
                        if (isActive) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.close, size: 14, color: textColor),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            onTap: () {
              _searchController.clear();
              setState(() {
                if (_activeEmployeeIds.isEmpty) {
                  _activeEmployeeIds.addAll(_clinicianNameMap.keys);
                } else {
                  _activeEmployeeIds.clear();
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: ColorManager.blueprime),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _activeEmployeeIds.isEmpty ? 'Show All' : 'Clear All',
                style: TextStyle(fontSize: 12, color: ColorManager.blueprime),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Weekly View ──────────────────────────────────────────────────────────

  Widget _buildWeeklyView(List<ClinicianCalendarVisitData> allVisits) {
    final days = List.generate(7, (i) => _weekStart.add(Duration(days: i)));
    const hours = [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20];
    const dayNames = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    return Column(
      children: [
        // ── Day headers ──────────────────────────────────────────────────
        Row(
          children: [
            const SizedBox(width: 56),
            ...List.generate(days.length, (i) {
              final d = days[i];
              final isToday = _isSameDay(d, DateTime.now());
              final isWeekend = i == 0 || i == 6;
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isWeekend
                        ? const Color(0xFFF7F7F7)
                        : isToday
                        ? const Color(0xFFF0F5FF)
                        : Colors.transparent,
                    border: const Border(
                      bottom: BorderSide(color: Color(0xFFEEEEEE)),
                      left: BorderSide(color: Color(0xFFEEEEEE)),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dayNames[i],
                            style: TextStyle(
                                fontSize: 11,
                                color: ColorManager.mediumgrey,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${d.day}',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: ColorManager.mediumgrey)),
                        const SizedBox(height: 5),
                      ],
                    ),
                  ),
                ),
              );
            }),
            SizedBox(
              width: 56,
              child: Column(children: [
                const SizedBox(height: 8),
                Text('EST\nGMT-5',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: ColorManager.mediumgrey)),
              ]),
            ),
          ],
        ),

        // ── Scrollable grid ───────────────────────────────────────────────
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left time labels
                  SizedBox(
                    width: 56,
                    child: Column(
                      children: hours
                          .map((h) => SizedBox(
                        height: 60,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8, top: 4),
                          child: Text(
                            h < 12
                                ? '$h AM'
                                : h == 12
                                ? '12 PM'
                                : '${h - 12} PM',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 10, color: ColorManager.mediumgrey),
                          ),
                        ),
                      ))
                          .toList(),
                    ),
                  ),

                  // Day columns
                  ...List.generate(days.length, (i) {
                    final day = days[i];
                    final isWeekend = i == 0 || i == 6;
                    final isToday = _isSameDay(day, DateTime.now());
                    final visits = isWeekend
                        ? <ClinicianCalendarVisitData>[]
                        : _visitsForDay(allVisits, day);

                    return Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: isWeekend
                              ? const Color(0xFFF7F7F7)
                              : isToday
                              ? const Color(0xFFF0F5FF)
                              : Colors.transparent,
                          border: const Border(left: BorderSide(color: Color(0xFFEEEEEE))),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final colW = constraints.maxWidth;
                            final groups = _groupOverlappingVisits(visits);
                            return Stack(
                              children: [
                                // Hour grid lines
                                Column(
                                  children: hours
                                      .map((_) => Container(
                                    height: 60,
                                    decoration: const BoxDecoration(
                                      border: Border(
                                          bottom: BorderSide(color: Color(0xFFEEEEEE))),
                                    ),
                                  ))
                                      .toList(),
                                ),
                                // Visit blocks — column-packed, every visit gets its own slot
                                ..._buildVisitWidgetsForGroups(
                                    groups, colW, hours, context),
                              ],
                            );
                          },
                        ),
                      ),
                    );
                  }),

                  // Right time labels
                  SizedBox(
                    width: 56,
                    child: Column(
                      children: hours
                          .map((h) => SizedBox(
                        height: 60,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8, top: 4),
                          child: Text(
                            h < 12
                                ? '$h AM'
                                : h == 12
                                ? '12 PM'
                                : '${h - 12} PM',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                                fontSize: 10, color: ColorManager.mediumgrey),
                          ),
                        ),
                      ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  double _hourOffset(int hour, int minute, int firstHour) =>
      ((hour - firstHour) * 60 + minute).toDouble();

  double _durationHeight(DateTime start, DateTime end) =>
      end.difference(start).inMinutes.toDouble().clamp(24.0, 300.0);

  // Builds Positioned widgets per group using real column-packing.
  // No threshold, no "+N more" — every visit gets its own slot, shrinking
  // width as needed to fit however many overlap.
  // Each block is wrapped in a Tooltip so hovering (desktop/web) shows
  // patient, time range, and clinician — tap still opens the full popup.
  List<Widget> _buildVisitWidgetsForGroups(
      List<List<ClinicianCalendarVisitData>> groups,
      double colW,
      List<int> hours,
      BuildContext context,
      ) {
    final widgets = <Widget>[];

    for (final group in groups) {
      final packed = _packOverlappingVisits(group);

      for (final p in packed) {
        final v = p.visit;
        final startDt = ClinicTime.parse(v.visiteDateTimeFrom) ?? DateTime.now();
        final endDt = ClinicTime.parse(v.visitDateTimeTo) ?? DateTime.now();
        final rawTop = _hourOffset(startDt.hour, startDt.minute, hours.first);
        final topOffset = rawTop.clamp(0.0, hours.length * 60.0);
        final rawHeight = _durationHeight(startDt, endDt);
        final height = rawTop < 0 ? (rawHeight + rawTop).clamp(24.0, 300.0) : rawHeight;

        // Always the real column count — no cap/threshold
        final slotW = (colW - 4) / p.totalColumns;
        final left = 2.0 + p.column * slotW;

        widgets.add(Positioned(
          top: topOffset,
          left: left,
          width: slotW - 1,
          height: height,
          child: Tooltip(
            waitDuration: const Duration(milliseconds: 300),
            preferBelow: false,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.fromLTRB(9, 4, 6, 4),
            decoration: BoxDecoration(
              color: _visitBgColor(v),
              borderRadius: BorderRadius.circular(4),
              border: Border(left: BorderSide(color: _visitBorderColor(v), width: 3)),
            ),
            textStyle: TextStyle(fontSize: 11, color: _visitTextColor(v)),
            message: 'Visit ${p.column + 1}\n${v.clinician?.name ?? 'Unassigned'}',
            child: InkWell(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              onTap: () => _showVisitDetail(context, v),
              child: _visitBlock(v, visitNumber: p.column + 1),
            ),
          ),
        ));
      }
    }

    return widgets;
  }

  // Assigns each visit a column via true pairwise time overlap,
  // and reports totalColumns = actual concurrency for that visit's own span
  // (not the transitively-linked group's total member count).
  List<_PackedVisit> _packOverlappingVisits(List<ClinicianCalendarVisitData> visits) {
    if (visits.isEmpty) return [];

    final sorted = List<ClinicianCalendarVisitData>.from(visits)
      ..sort((a, b) {
        final aStart = ClinicTime.parse(a.visiteDateTimeFrom) ?? DateTime.now();
        final bStart = ClinicTime.parse(b.visiteDateTimeFrom) ?? DateTime.now();
        return aStart.compareTo(bStart);
      });

    final List<DateTime> columnEnd = [];
    final Map<ClinicianCalendarVisitData, int> assignedColumn = {};

    for (final v in sorted) {
      final start = ClinicTime.parse(v.visiteDateTimeFrom);
      final end = ClinicTime.parse(v.visitDateTimeTo);
      if (start == null || end == null) continue;

      int placedCol = -1;
      for (int i = 0; i < columnEnd.length; i++) {
        if (!start.isBefore(columnEnd[i])) {
          placedCol = i;
          break;
        }
      }
      if (placedCol == -1) {
        placedCol = columnEnd.length;
        columnEnd.add(end);
      } else {
        columnEnd[placedCol] = end;
      }
      assignedColumn[v] = placedCol;
    }

    final result = <_PackedVisit>[];
    for (final v in sorted) {
      final start = ClinicTime.parse(v.visiteDateTimeFrom);
      final end = ClinicTime.parse(v.visitDateTimeTo);
      if (start == null || end == null) continue;

      int maxConcurrent = 1;
      for (final other in sorted) {
        final oStart = ClinicTime.parse(other.visiteDateTimeFrom);
        final oEnd = ClinicTime.parse(other.visitDateTimeTo);
        if (oStart == null || oEnd == null) continue;
        if (start.isBefore(oEnd) && end.isAfter(oStart)) {
          final otherCol = assignedColumn[other]! + 1;
          if (otherCol > maxConcurrent) maxConcurrent = otherCol;
        }
      }
      result.add(_PackedVisit(v, assignedColumn[v]!, maxConcurrent));
    }
    return result;
  }

  // LayoutBuilder threshold: below a minimum height, drop the
  // clinician-name line entirely instead of overflowing the block.
  Widget _visitBlock(
      ClinicianCalendarVisitData v, {
        int visitNumber = 1,
      }) {
    final bg = _visitBgColor(v);
    final border = _visitBorderColor(v);
    final text = _visitTextColor(v);

    return LayoutBuilder(
      builder: (context, constraints) {
        const double minHeightForSubtitle = 32;
        final showSubtitle = constraints.maxHeight >= minHeightForSubtitle;

        return Container(
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border(left: BorderSide(color: border, width: 3)),
          ),
          padding: const EdgeInsets.fromLTRB(6, 3, 4, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Visit $visitNumber",
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600, color: text),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              if (showSubtitle)
                Text(
                  v.clinician?.name ?? 'Unassigned',
                  style: TextStyle(fontSize: 9, color: text.withOpacity(0.7)),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
            ],
          ),
        );
      },
    );
  }

  // Group overlapping visits into connected clusters — chained/transitive
  // grouping used only to bucket visits before column packing.

  List<List<ClinicianCalendarVisitData>> _groupOverlappingVisits(
      List<ClinicianCalendarVisitData> visits) {
    if (visits.isEmpty) return [];
    final sorted = List<ClinicianCalendarVisitData>.from(visits)
      ..sort((a, b) {
        final aStart = ClinicTime.parse(a.visiteDateTimeFrom) ?? DateTime.now();
        final bStart = ClinicTime.parse(b.visiteDateTimeFrom) ?? DateTime.now();
        return aStart.compareTo(bStart);
      });
    final groups = <List<ClinicianCalendarVisitData>>[];
    for (final visit in sorted) {
      final startDt = ClinicTime.parse(visit.visiteDateTimeFrom);
      final endDt = ClinicTime.parse(visit.visitDateTimeTo);
      if (startDt == null || endDt == null) continue;
      bool added = false;
      for (final group in groups) {
        final overlaps = group.any((existing) {
          final eStart = ClinicTime.parse(existing.visiteDateTimeFrom);
          final eEnd = ClinicTime.parse(existing.visitDateTimeTo);
          if (eStart == null || eEnd == null) return false;
          return startDt.isBefore(eEnd) && endDt.isAfter(eStart);
        });
        if (overlaps) {
          group.add(visit);
          added = true;
          break;
        }
      }
      if (!added) groups.add([visit]);
    }
    return groups;
  }

  // ─── Monthly View ─────────────────────────────────────────────────────────

  Widget _buildMonthlyView(List<ClinicianCalendarVisitData> allVisits) {
    const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final firstDay = DateTime(_currentDate.year, _currentDate.month, 1);
    final lastDay = DateTime(_currentDate.year, _currentDate.month + 1, 0);
    final startOffset = firstDay.weekday % 7;
    final totalCells = startOffset + lastDay.day;
    final rows = (totalCells / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            children: List.generate(
              7,
                  (i) => Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(dayNames[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF888888),
                          fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              child: Column(
                children: List.generate(rows, (row) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(7, (col) {
                        final isWeekend = col == 0 || col == 6;
                        final cellIndex = row * 7 + col;
                        final dayNum = cellIndex - startOffset + 1;
                        final isCurrentMonth = dayNum >= 1 && dayNum <= lastDay.day;
                        final cellDate = isCurrentMonth
                            ? DateTime(_currentDate.year, _currentDate.month, dayNum)
                            : null;
                        final isToday = cellDate != null && _isSameDay(cellDate, today);
                        final visits = (!isWeekend && cellDate != null)
                            ? _visitsForDay(allVisits, cellDate)
                            : <ClinicianCalendarVisitData>[];

                        int? overflowDay;
                        if (!isCurrentMonth) {
                          if (cellIndex < startOffset) {
                            final prevLast =
                            DateTime(_currentDate.year, _currentDate.month, 0);
                            overflowDay = prevLast.day - (startOffset - cellIndex - 1);
                          } else {
                            overflowDay = dayNum - lastDay.day;
                          }
                        }

                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 140),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: const Color(0xFFEEEEEE)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8, bottom: 6),
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: isCurrentMonth
                                          ? _monthDayNumber(dayNum, isToday,
                                          isWeekend: isWeekend,
                                          monthName: dayNum == 1
                                              ? _shortMonth(_currentDate.month)
                                              : null)
                                          : Text('${overflowDay ?? ''}',
                                          style: const TextStyle(
                                              fontSize: 13, color: Color(0xFFCCCCCC))),
                                    ),
                                  ),
                                  if (visits.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                                      child: Wrap(
                                        spacing: 3,
                                        runSpacing: 3,
                                        children: visits
                                            .map((v) => InkWell(
                                          splashColor: Colors.transparent,
                                          highlightColor: Colors.transparent,
                                          hoverColor: Colors.transparent,
                                          onTap: () => _showVisitDetail(context, v),
                                          child: _monthVisitChip(v),
                                        ))
                                            .toList(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _monthDayNumber(int day, bool isToday,
      {bool isWeekend = false, String? monthName}) {
    final textColor = isToday
        ? ColorManager.blueprime
        : isWeekend
        ? const Color(0xFFBBBBBB)
        : const Color(0xFF333333);

    final todayDecoration = isToday
        ? BoxDecoration(
      color: const Color(0xFFF0F5FF),
      border: Border.all(color: ColorManager.blueprime, width: 1.5),
      borderRadius: BorderRadius.circular(6),
    )
        : null;

    final dayBox = Container(
      width: 28,
      height: 28,
      decoration: todayDecoration,
      child: Center(
        child: Text('$day',
            style: TextStyle(
                fontSize: 13,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                color: textColor)),
      ),
    );

    if (monthName != null) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$monthName ',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: textColor)),
        dayBox,
      ]);
    }
    return dayBox;
  }

  String _shortMonth(int month) {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return names[month - 1];
  }

  Widget _monthVisitChip(ClinicianCalendarVisitData v) {
    final bg = _visitBgColor(v);
    final border = _visitBorderColor(v);
    final text = _visitTextColor(v);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border(left: BorderSide(color: border, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(v.patientName,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: text)),
          Text(v.visitTypeName,
              style: TextStyle(fontSize: 10, color: text.withOpacity(0.8))),
          Text(v.clinician?.name ?? 'Unassigned',
              style: TextStyle(fontSize: 9, color: text.withOpacity(0.7))),
        ],
      ),
    );
  }
}