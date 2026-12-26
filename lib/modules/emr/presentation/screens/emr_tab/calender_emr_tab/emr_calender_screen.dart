import 'dart:async';

import 'package:symmetry_emr/app/services/api/emr_data_version.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/calender_tab_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/map_tab_emr.dart';

export 'emr_month_list_card.dart' show apptAccent;

// ── Color Helpers ─────────────────────────────────────────────────────────────
Color apptBg(String type) {
  switch (type) {
    case 'SOC':    return const Color(0xFFB2DFDB);
    case 'RECERT': return const Color(0xFFFFF9C4);
    case 'PRN':    return const Color(0xFFDCEDC8);
    case 'ROC':    return const Color(0xFFFFCCBC);
    default:       return Colors.grey.shade100;
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────
/// The date and Week/Month choice of a Calendar sub-view, kept by the screen
/// so switching Calendar <-> Map does not send you back to today.
class EmrCalendarNav {
  DateTime? date;
  bool isMonth = false;
}

class EMRCalendarScreen extends StatefulWidget {
  const EMRCalendarScreen({super.key});
  @override
  State<EMRCalendarScreen> createState() => _EMRCalendarScreenState();
}

class _EMRCalendarScreenState extends State<EMRCalendarScreen> with EmrTabShown {
  int _tab = 0;

  /// Loaded visits by month ("yyyy-MM"). Each month loads once and is kept
  /// (in [EmrDataCache] too, for the session); a month is refreshed quietly
  /// when this tab is shown again and it is stale.
  final Map<String, List<ClinicianCalendarVisitData>> _months = {};
  final Set<String> _inFlight = {};
  List<ClinicianCalendarVisitData> _visits = const [];

  /// The month keys the range on screen needs.
  Set<String> _visibleKeys = {};
  bool _everLoaded = false;

  final EmrCalendarNav _calendarNav = EmrCalendarNav();
  final EmrCalendarNav _mapNav = EmrCalendarNav();

  static String _key(DateTime d) => 'cal:month:${d.year}-${d.month.toString().padLeft(2, '0')}';

  @override
  int get tabIndex => 1;

  @override
  void onTabShown() {
    // Quiet refresh of what is on screen, if stale.
    _ensureKeys(_visibleKeys.map(_dateOf).toList());
  }

  static DateTime _dateOf(String key) {
    final p = key.substring('cal:month:'.length).split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), 1);
  }

  @override
  void initState() {
    super.initState();
    final today = ClinicTime.today();
    _calendarNav.date = today;
    _mapNav.date = today;
    _ensureRange(today, today);
    EmrDataVersion.notifier.addListener(_onDataChanged);
    // Visits assigned or moved elsewhere (RIS Scheduler, the office) show
    // without a page reload: the months on screen are fetched again quietly
    // while the calendar is the tab showing.
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && EmrActiveTab.notifier.value == tabIndex) _refreshVisible();
    });
  }

  Timer? _changeDebounce;
  Timer? _pollTimer;

  /// Something was saved, e.g. a form submitted from a visit opened here
  /// (task list 1.4: its visits are created and assigned on Submit): reload
  /// the months on screen when the calendar is the tab showing, so the new
  /// visits and their clinicians show without switching tabs.
  void _onDataChanged() {
    _changeDebounce?.cancel();
    _changeDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted && EmrActiveTab.notifier.value == tabIndex) onTabShown();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _changeDebounce?.cancel();
    EmrDataVersion.notifier.removeListener(_onDataChanged);
    super.dispose();
  }

  /// Loads whatever months [from]..[to] touch that are missing or stale.
  void _ensureRange(DateTime from, DateTime to) {
    final months = <DateTime>[];
    var m = DateTime(from.year, from.month, 1);
    final last = DateTime(to.year, to.month, 1);
    while (!m.isAfter(last)) {
      months.add(m);
      m = DateTime(m.year, m.month + 1, 1);
    }
    _visibleKeys = months.map(_key).toSet();
    _ensureKeys(months);
  }

  void _ensureKeys(List<DateTime> months) {
    var changed = false;
    for (final month in months) {
      final key = _key(month);
      final cached = EmrDataCache.peek<List<ClinicianCalendarVisitData>>(key);
      if (cached != null && !identical(_months[key], cached)) {
        _months[key] = cached;
        changed = true;
      }
      final needs = cached == null || EmrDataCache.needsRefresh(key);
      if (needs && !_inFlight.contains(key)) _fetchMonth(month);
    }
    if (changed || !mounted) {
      _rebuildVisits();
    } else {
      setState(() {});
    }
  }

  Future<void> _fetchMonth(DateTime month) async {
    final key = _key(month);
    _inFlight.add(key);
    if (mounted) setState(() {});
    final dateFrom = ClinicTime.ymd(DateTime(month.year, month.month, 1));
    final dateTo = ClinicTime.ymd(DateTime(month.year, month.month, DateUtils.getDaysInMonth(month.year, month.month)));
    List<ClinicianCalendarVisitData>? result;
    try {
      result = await getClinicianCalendarVisits(context: context, dateFrom: dateFrom, dateTo: dateTo);
    } catch (_) {
      result = null;
    }
    _inFlight.remove(key);
    if (result != null) EmrDataCache.put(key, result);
    if (!mounted) return;
    _months[key] = result ?? _months[key] ?? const [];
    _rebuildVisits();
  }

  void _rebuildVisits() {
    if (!mounted) return;
    setState(() {
      _everLoaded = _everLoaded || _months.isNotEmpty;
      _visits = [for (final v in _months.values) ...v];
    });
  }

  /// Edit Details saved [updated]: swap it into its month at once (and into
  /// the session cache, so a cache read can't put the old row back) before
  /// the quiet refetch confirms it.
  void _applyVisitUpdate(ClinicianCalendarVisitData updated) {
    if (updated.visitId == null) return;
    for (final key in _months.keys.toList()) {
      final list = _months[key]!;
      final i = list.indexWhere((v) => v.visitId == updated.visitId);
      if (i < 0) continue;
      final next = [...list]..[i] = updated;
      _months[key] = next;
      EmrDataCache.put(key, next);
    }
    _rebuildVisits();
  }

  /// The calendar's refresh button: the months on screen are fetched again.
  void _refreshVisible() {
    for (final key in _visibleKeys) {
      if (!_inFlight.contains(key)) _fetchMonth(_dateOf(key));
    }
  }

  /// The range on screen is still loading some month for the first time.
  bool get _visibleLoading => _visibleKeys.any((k) => _inFlight.contains(k) && !_months.containsKey(k));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),

            // ── TabBar ──────────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (i) {
                final label = i == 0 ? 'Calendar' : 'Map';
                final active = _tab == i;
                return InkWell(
                  splashColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  onTap: () => setState(() => _tab = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                              color: active ? ColorManager.blueprime : Colors.grey,
                            )),
                        const SizedBox(height: 4),
                        Container(
                          height: 3, width: 100,
                          color: active ? ColorManager.blueprime : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            // ── Body ────────────────────────────────────────────────────────
            // The skeleton shows only until the very first load is in; after
            // that, moving to a month not loaded yet shows a thin progress
            // line over the grid instead.
            Expanded(
              child: EmrLoadSwitch(
                loading: !_everLoaded,
                showBar: false,
                skeleton: const EmrWeekShimmer(),
                builder: (_) => Stack(
                  children: [
                    Positioned.fill(
                      child: _tab == 0
                          ? CalendarView(
                              visits: _visits,
                              nav: _calendarNav,
                              onRangeChanged: _ensureRange,
                              onRefresh: _refreshVisible,
                            )
                          : MapView(
                              visits: _visits,
                              loadingVisits: _visibleLoading,
                              nav: _mapNav,
                              onRangeChanged: _ensureRange,
                              onRefresh: _refreshVisible,
                              onVisitUpdated: _applyVisitUpdate,
                            ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: EmrLoadingBar(loading: _visibleLoading),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
