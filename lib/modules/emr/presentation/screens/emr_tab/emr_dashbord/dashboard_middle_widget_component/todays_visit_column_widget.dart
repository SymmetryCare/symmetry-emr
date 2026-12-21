import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/upcoming_dashboard_visits.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_code.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/authorization_status_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_documentation_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/need_correction_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/new_visit_request_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/pending_documentation_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recreate_reassessment_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/open_emr_patient.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/assitant_review_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/discharge_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/mised_visit_discharge.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/recert_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/view_start_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/reschedule_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/miss_visit_popup.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/new_visit_request_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/pending_forms_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/company_identity/widgets/whitelabelling/success_popup.dart';

// ── Poll interval (adjust as needed) ─────────────────────────────────────────
const Duration _kPollInterval = Duration(seconds: 15);
const String _kVisitsKey = 'dash:todays-visits';
const String _kCountsKey = 'dash:stat-counts';

class DashboardTodaysVisitMidleColumnWidgets extends StatefulWidget {
  const DashboardTodaysVisitMidleColumnWidgets({super.key});

  @override
  State<DashboardTodaysVisitMidleColumnWidgets> createState() =>
      _DashboardTodaysVisitMidleColumnWidgetsState();
}

class _DashboardTodaysVisitMidleColumnWidgetsState
    extends State<DashboardTodaysVisitMidleColumnWidgets>
    with WidgetsBindingObserver, EmrTabShown {
  // ── Filter state ───────────────────────────────────────────────────────────
  String _selectedFilter = 'All';

  // ── Visits data state ──────────────────────────────────────────────────────
  List<EmrPatientVisitModel> _allVisits = [];
  bool _isLoading = true;
  bool _countsLoaded = false; // false until the stat counts are known
  bool _summaryDone = false;
  DashboardSummary? _summary; // recerts / authorization / documentation counts
  /// The visits the Recerts popup builds its tabs from, for the card's #/#/#.
  List<ClinicianCalendarVisitData>? _recertCalendar;
  bool _recertCalendarDone = false;
  bool _isRefreshing = false; // silent background refresh flag
  String? _errorMessage;

  // ── Stat counts ────────────────────────────────────────────────────────────
  int _newVisitRequestCount = 0;
  int _needCorrectionCount = 0;

  // ── Polling timer + lifecycle guard ────────────────────────────────────────
  Timer? _pollTimer;
  bool _disposed = false;

  // ── Computed filtered list ─────────────────────────────────────────────────
  List<EmrPatientVisitModel> get _filteredVisits => _applyFilter(_allVisits);

  /// "Visit# 1, 2, 3 …": each visit's place in today's whole round, so the
  /// numbers don't change with the filter. Worked out again only when the
  /// list is reloaded.
  List<EmrPatientVisitModel>? _orderFor;
  Map<int, int> _orderCache = const {};
  Map<int, int> get _visitOrder {
    if (!identical(_orderFor, _allVisits)) {
      _orderFor = _allVisits;
      _orderCache = visitOrderOfDay<EmrPatientVisitModel>(
        _allVisits,
        id: (v) => v.visitId,
        start: (v) => ClinicTime.parse(v.visiteDateTimeFrom),
      );
    }
    return _orderCache;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Back on this tab (or built again): show what was loaded last, with no
    // skeleton, and refresh quietly. Only the very first load shows one.
    final cachedVisits = EmrDataCache.peek<List<EmrPatientVisitModel>>(_kVisitsKey);
    final cachedCounts = EmrDataCache.peek<List<int>>(_kCountsKey);
    if (cachedVisits != null) {
      _allVisits = cachedVisits;
      _isLoading = false;
    }
    _summary = EmrDataCache.peek<DashboardSummary>(kDashboardSummaryKey);
    _recertCalendar =
        EmrDataCache.peek<List<ClinicianCalendarVisitData>>(kRecertCalendarKey);
    if (cachedCounts != null) {
      _newVisitRequestCount = cachedCounts[0];
      _needCorrectionCount = cachedCounts[1];
      _countsLoaded = true;
    }
    if (cachedVisits == null || EmrDataCache.needsRefresh(_kVisitsKey, maxAge: _kPollInterval)) {
      _loadAll(showFullLoader: cachedVisits == null);
    }
    // Start polling
    _startPolling();
    // Something saved (e.g. an alert added in Visit Details): reload now,
    // not at the next poll, so a new alert dot shows straight away.
    EmrDataVersion.notifier.addListener(_onDataChanged);
  }

  Timer? _changeDebounce;

  void _onDataChanged() {
    _changeDebounce?.cancel();
    // Several saves in a row (alert + its discipline links) → one reload.
    _changeDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted && !_disposed && EmrActiveTab.notifier.value == tabIndex) _loadAll();
    });
  }

  @override
  int get tabIndex => 0;

  @override
  void onTabShown() {
    if (EmrDataCache.needsRefresh(_kVisitsKey, maxAge: _kPollInterval)) _loadAll();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPolling();
    _changeDebounce?.cancel();
    EmrDataVersion.notifier.removeListener(_onDataChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ── Lifecycle: pause polling when app is not visible/resumed ────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      _loadAll(); // silent refresh on return
    } else {
      _stopPolling();
    }
  }

  // ── Polling control ─────────────────────────────────────────────────────────
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_kPollInterval, (_) {
      // Quiet refresh; not while another tab is on screen.
      if (mounted && !_disposed && EmrActiveTab.notifier.value == tabIndex) _loadAll();
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  // ── Safe setState (blocks renders after teardown) ───────────────────────────
  void _safeSetState(VoidCallback fn) {
    if (!mounted || _disposed) return;
    setState(fn);
  }

  // ── Master load function ───────────────────────────────────────────────────
  /// [showFullLoader] true  → shows the spinner (first load / manual refresh)
  /// [showFullLoader] false → silent background update
  Future<void> _loadAll({bool showFullLoader = false}) async {
    if (!mounted || _disposed) return;

    if (showFullLoader) {
      _safeSetState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      _safeSetState(() => _isRefreshing = true);
    }

    final ok = await Future.wait([
      _loadVisits(last: false),
      _loadStatCounts(),
      _loadSummary(last: false),
      _loadRecertCalendar(last: false),
    ]);
    // One quiet retry of whatever failed (a dropped or timed-out request),
    // before showing an error or '-'.
    if (ok.contains(false) && mounted && !_disposed) {
      await Future.delayed(const Duration(milliseconds: 1500));
      await Future.wait([
        if (!ok[0]) _loadVisits(),
        if (!ok[1]) _loadStatCounts(),
        if (!ok[2]) _loadSummary(),
        if (!ok[3]) _loadRecertCalendar(),
      ]);
    }

    _safeSetState(() {
      _isLoading = false;
      _isRefreshing = false;
    });
  }

  // ── Load today's visits (all from API, filter client-side) ─────────────────
  /// True when loaded. [last] false: a failure is retried, so no error yet.
  Future<bool> _loadVisits({bool last = true}) async {
    try {
      // Always fetch 'all' from API; filtering is applied client-side so
      // switching the dropdown never triggers a new network call.
      final result = await getEmrPatientVisitList(
        context: context,
        searchFilter: 'all',
      );
      // A completed visit is done: it is not on Today's Visits (it can't be started again).
      final open = result.visits.where((v) => !v.isVisitCompleted).toList();
      EmrDataCache.put(_kVisitsKey, open);
      _safeSetState(() {
        _allVisits = open;
        _errorMessage = null;
      });
      return true;
    } catch (e) {
      if (last) {
        _safeSetState(() =>
        _errorMessage = 'Failed to load visits. Tap refresh to retry.');
      }
      debugPrint('Error loading visits: $e');
      return false;
    }
  }

  // ── Load stat-card counts ──────────────────────────────────────────────────
  Future<bool> _loadStatCounts() async {
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      // Both at once; the correction count is the list's total, so one row
      // is enough (it used to load every task just to count them).
      final (visitData, taskData) = await (
        getRequestVisitList(
          context,
          clinicianId: clinicianId,
          visitStatus: 'pending',
          patientName: 'all',
        ),
        getMyTasksList(
          context,
          tab: 'needs_correction',
          page: 1,
          limit: 1,
        ),
      ).wait;
      final counts = [visitData.visits.length, taskData.total];
      EmrDataCache.put(_kCountsKey, counts);
      _safeSetState(() {
        _newVisitRequestCount = counts[0];
        _needCorrectionCount = counts[1];
        _countsLoaded = true;
      });
      return true;
    } catch (e) {
      debugPrint('Error loading stat counts: $e');
      return false;
    }
  }

  // ── Recerts / authorization / documentation counts ────────────────────────
  Future<bool> _loadSummary({bool last = true}) async {
    final s = await getDashboardSummary(context);
    _safeSetState(() {
      if (s != null || last) _summaryDone = true;
      if (s != null) _summary = s;
    });
    return s != null;
  }

  Future<bool> _loadRecertCalendar({bool last = true}) async {
    final visits = await loadRecertCalendar(context, ClinicTime.today());
    _safeSetState(() {
      if (visits != null || last) _recertCalendarDone = true;
      if (visits != null) _recertCalendar = visits;
    });
    return visits != null;
  }

  /// Recerts, Reassessments, Supervisory Visits card: how many each tab of
  /// its popup lists, as "#/#/#".
  String _recertCounts() {
    final s = _summary;
    if (s == null) return _summaryDone ? '-' : '...';
    final calendar = _recertCalendar;
    if (calendar == null && !_recertCalendarDone) return '...';
    final c = recertTabCounts(
      s.recerts,
      UpcomingDashboardVisits(calendar ?? const [], ClinicTime.today()),
    );
    return '${c.recerts}/${c.reassessments}/${c.supervisory}';
  }

  /// The count shown on a summary card: '-' only if it never loaded.
  String _summaryCount(int Function(DashboardSummary s) pick) {
    final s = _summary;
    if (s != null) return '${pick(s)}';
    return _summaryDone ? '-' : '...'; // '...' draws a shimmer
  }

  // ── Manual refresh (shows spinner) ────────────────────────────────────────
  void _manualRefresh() => _loadAll(showFullLoader: true);

  // ── Filter change (instant — no network call) ─────────────────────────────
  void _onFilterChanged(String value) {
    _safeSetState(() => _selectedFilter = value);
  }

  // ── Client-side filter ─────────────────────────────────────────────────────
  List<EmrPatientVisitModel> _applyFilter(List<EmrPatientVisitModel> all) {
    switch (_selectedFilter) {
      case 'Scheduled':
        return all
            .where((v) =>
        !v.isVisitCompleted && !v.isVisitMissed && !v.isRescheduled)
            .toList();
      case 'Missed':
        return all.where((v) => v.isVisitMissed).toList();
      case 'Rescheduled':
        return all.where((v) => v.isRescheduled).toList();
      case 'All':
      default:
        return all;
    }
  }

  // ── Safe initials helper (fixes RangeError on empty/multi-space names) ──────
  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+')) // collapse any run of whitespace
        .where((p) => p.isNotEmpty) // drop empty segments
        .toList();

    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Stat cards ────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _statCard(
                        'New Visit Request\n ',
                        '$_newVisitRequestCount',
                        ColorManager.blueprime,
                        'images/emr_clinician/account_plus.png',
                            () {
                          showEmrCardDialog(
                            context: context,
                            builder: (_) => const NewVisitRequestPopup(),
                          ).then((_) => _loadAll());
                        },
                      ),
                    ),
                    Expanded(
                      child: _statCard(
                        'Recerts, Reassessments,\nSupervisory Visits',
                        _recertCounts(),
                        ColorManager.purpleBlack,
                        'images/emr_clinician/text_box.png',
                            () => showEmrCardDialog(
                          context: context,
                          builder: (_) => const RecertReassessmentPopup(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _statCard(
                        'Authorization\nStatus',
                        _summaryCount((s) => s.authorizationCount),
                        ColorManager.skini,
                        'images/emr_clinician/check_all.png',
                            () => showEmrCardDialog(
                          context: context,
                          builder: (_) => const AuthorizationStatusPopup(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _statCard(
                        'Late Documentation',
                        _summaryCount((s) => s.lateCount),
                        Colors.redAccent,
                        'images/emr_clinician/clock_alert.png',
                            () => showEmrCardDialog(
                          context: context,
                          builder: (_) => const LateDocumentationPopup(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _statCard(
                        'Needs Corrections',
                        '$_needCorrectionCount',
                        ColorManager.purpleBlack,
                        'images/emr_clinician/circle_edit.png',
                            () => showEmrCardDialog(
                          context: context,
                          builder: (_) => const NeedCorrectionPopup(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _statCard(
                        "Today's Documentation",
                        _summaryCount((s) => s.pendingCount),
                        ColorManager.pink,
                        'images/emr_clinician/clock.png',
                            () =>
                                showEmrCardDialog(
                          context: context,
                          builder: (_) => const PendingDocumentationPopup(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Visits list ────────────────────────────────────────────────────
        Expanded(child: _buildVisitsList()),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  VISITS LIST
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildVisitsList() {
    return Column(
      children: [
        // ── Header row ───────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Visits",
                style: SearchDropdownConst.customTextStyle(context),
              ),
              // Alert legend (what the row dots mean), centred between the
              // title and the filter
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Center(child: VisitAlertLegend()),
                ),
              ),

              // Refresh + filter
              Row(
                children: [
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: _manualRefresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    color: Colors.grey.shade500,
                    tooltip: 'Refresh',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                  CustomDropdown(
                    items: const ['All', 'Scheduled', 'Missed', 'Rescheduled'],
                    initialValue: _selectedFilter,
                    alignedMinWidth: 112,
                    // Filter is instant — no network round-trip
                    onChanged: (v) => _onFilterChanged(v ?? 'All'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppPadding.p12,),
          child: Divider(height: 1),
        ),

        // ── Body ─────────────────────────────────────────────────────────
        Expanded(child: _buildBody()),
      ],
    );
  }

  /// Skeleton while the first load runs, then the list fades in. A quiet
  /// refresh (polling, tab switch) never goes back to the skeleton.
  Widget _buildBody() {
    return EmrLoadSwitch(
      loading: _isLoading,
      skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 7),
      builder: (_) => _buildBodyContent(),
    );
  }

  Widget _buildBodyContent() {

    // Error — show only when list is empty (so stale data stays visible)
    if (_errorMessage != null && _allVisits.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 32, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _manualRefresh,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final visits = _filteredVisits;

    if (visits.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy, size: 32, color: ColorManager.mediumgrey),
            const SizedBox(height: 8),
            Text(
              _selectedFilter == 'All'
                  ? 'No visits found!'
                  : 'No $_selectedFilter visits found!',
              style: AllNoDataAvailable.customTextStyle(context)
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12),
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ListView.separated(
          padding: const EdgeInsets.only(bottom: 12),
          itemCount: visits.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _buildVisitCard(visits[i]),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  VISIT CARD
  // ══════════════════════════════════════════════════════════════════════════
  /// A row that turns over to show its alerts when its alert dot is tapped
  /// (a row tap opens Visit Details). Keyed by visit so a flipped card stays
  /// flipped through polling and filter changes.
  Widget _buildVisitCard(EmrPatientVisitModel visit) => VisitAlertFlipCard(
        key: ValueKey('todays-visit-${visit.visitId}'),
        visit: visit,
        front: (context, flip) => _buildVisitFront(visit, flip),
      );

  Widget _buildVisitFront(EmrPatientVisitModel visit, ValueChanged<VisitAlertKind> flipToAlert) {
    // The server's alert kinds, less those just resolved with Review.
    final alertKinds = VisitAlertsCleared.shownKinds(visit.visitId, visit.patientId, visit.alerts);

    // "A" badge: authorized (green) or not (red).
    final authColor = visit.isAuthorized ? EmrC.completed : EmrC.missed;

    // Left strip: the visit type's code (SOC, RECERT, PRN, SUPERVISORY, REVISIT) on its
    // colour, the full name in the tooltip.
    final typeCode = todayVisitStripCode(visit.visitTypeName);
    final typeColors = visitTypeColors(typeCode);
    final cardColor = typeColors.text;
    final order = _visitOrder[visit.visitId];

    // Initials (safe — handles empty names and multiple/leading/trailing spaces)
    final initials = _initialsFor(visit.patientName);

    // Time range
    String formattedTime = '';
    try {
      final from = ClinicTime.parse(visit.visiteDateTimeFrom)!;
      final to = ClinicTime.parse(visit.visitDateTimeTo)!;
      final fmt = DateFormat('h:mm a');
      formattedTime = '${fmt.format(from)}-${fmt.format(to)}';
    } catch (_) {}

    return InkWell(
      splashColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      // ── Disable tap when MISSED ──
      onTap: visit.isVisitMissed == true
          ? null
          : () {
        context
            .read<EMRNavigationController>()
            .passVisitId(id: visit.visitId);
        context
            .read<EMRNavigationController>()
            .openScheduleVisit();
      },
      child: Opacity(
        // ── Gray out entire card when MISSED ──
        opacity: visit.isVisitMissed == true ? 0.45 : 1.0,
        child: AbsorbPointer(
          // ── Block all child taps when MISSED ──
          absorbing: visit.isVisitMissed == true,
          child: Container(
            margin: const EdgeInsets.only(top: 6),
            clipBehavior: Clip.antiAlias,
            decoration: emrRowCardDecoration(),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Visit type strip (SOC / RECERT / PRN …)
                    Tooltip(
                      message: visit.visitTypeName,
                      child: Container(
                        width: 18,
                        height: 80,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          // ── Gray strip when MISSED ──
                          color: visit.isVisitMissed == true ? Colors.grey.shade300 : typeColors.strip,
                        ),
                        alignment: Alignment.center,
                        child: RotatedBox(
                          quarterTurns: 3,
                          // A long word (SUPERVISORY) shrinks to fit instead of being cut.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              typeCode,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: visit.isVisitMissed == true ? Colors.grey.shade700 : typeColors.text,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            spacing: 5,
                            children: [
                              // ── Missed badge ──
                              if (visit.isVisitMissed == true)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Container(
                                    height: 20,
                                    width: 120,
                                    decoration: BoxDecoration(
                                      color: Colors.red.withAlpha(50),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Visit missed',
                                        style: EMRListViewHead
                                            .customTextStyle(context)
                                            .copyWith(
                                          color: Colors.red,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const Offstage(),

                              // Alert dots (one per alert kind); tap a dot →
                              // flip to that kind's alerts
                              Padding(
                                padding: const EdgeInsets.only(right: 4, top: 3),
                                child: VisitAlertDots(
                                  kinds: alertKinds,
                                  onTap: alertKinds.isEmpty ? null : flipToAlert,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 5),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Avatar
                              // Photo and name open the patient's chart; the
                              // rest of the row opens Visit Details.
                              EmrPatientTap(
                                patientId: visit.patientId,
                                closeRoutes: 0,
                                child: EmrAvatar(url: visit.patientImgUrl, name: visit.patientName, radius: 22, color: cardColor),
                              ),
                              const SizedBox(width: 12),
                              // Patient info
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      // Its place in today's round (by start time).
                                      order == null ? 'Visit#' : 'Visit# $order',
                                      style: const TextStyle(
                                          fontSize: 10, color: Colors.grey),
                                    ),
                                    EmrPatientTap(
                                      patientId: visit.patientId,
                                      closeRoutes: 0,
                                      child: Text(
                                        visit.patientName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      visit.primaryDiagnosis,
                                      style: const TextStyle(
                                          fontSize: 11, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              // Charge
                              Expanded(
                                flex: 1,
                                child: Text(
                                  '\$${visit.visitCharge.toStringAsFixed(2)}',
                                  textAlign: TextAlign.left,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              // Authorization badge
                              Tooltip(
                                message: visit.isAuthorized ? 'Authorized' : 'Not authorized',
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: authColor.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'A',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: authColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // AI summary of the patient, as on New Visit Request.
                              _aiSummaryButton(visit),
                              const SizedBox(width: 16),
                              // Time
                              Expanded(
                                flex: 2,
                                child: Text(
                                  formattedTime,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // ── Start Visit (disabled when MISSED) ──
                              _actionItem(
                                Icons.play_arrow,
                                'Start Visit',
                                visit.isVisitMissed == true
                                    ? Colors.grey
                                    : Colors.blue,
                                onTap: visit.isVisitMissed == true
                                    ? null
                                    : () => _showStartVisit(visit),
                              ),
                              const SizedBox(width: 18),

                              // ── Reschedule (disabled when MISSED) ──
                              InkWell(
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: visit.isVisitMissed == true
                                    ? null
                                    : () => showDialog(
                                  context: context,
                                  builder: (_) =>
                                      RescheduleVisitTodaysVisit(
                                          visitId: visit.visitId),
                                ).then((_) => _loadAll()),
                                child: Column(
                                  children: [
                                    SvgPicture.asset(
                                      "images/emr_clinician/mdi_reschedule.svg",
                                      colorFilter: visit.isVisitMissed == true
                                          ? const ColorFilter.mode(
                                          Colors.grey, BlendMode.srcIn)
                                          : null,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Reschedule',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: visit.isVisitMissed == true
                                            ? Colors.grey
                                            : Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 18),

                              // ── Miss Visit (disabled when MISSED) ──
                              _actionItem(
                                null,
                                'Miss Visit',
                                visit.isVisitMissed == true
                                    ? Colors.grey
                                    : Colors.red,
                                iconAsset: 'assets/png/cancel.png',
                                labelWeight: FontWeight.w600,
                                onTap: visit.isVisitMissed == true
                                    ? null
                                    : () => showDialog(
                                  context: context,
                                  builder: (_) => MissVisitTodaysVisit(
                                    visitId: visit.visitId,
                                    ptId: visit.patientId,
                                  ),
                                ).then((_) => _loadAll()),
                              ),
                              const SizedBox(width: 20),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The "i" on a row: an AI summary of the patient in categories, with a
  /// link to the patient's chart. Its own tap, so the row (Visit Details)
  /// does not open.
  Widget _aiSummaryButton(EmrPatientVisitModel visit) {
    return Tooltip(
      message: 'AI summary of the patient',
      child: InkWell(
        key: ValueKey('todays-visit-ai-${visit.visitId}'),
        borderRadius: BorderRadius.circular(10),
        onTap: visit.patientId > 0
            ? () => showPatientAiSummary(
                  context,
                  patientId: visit.patientId,
                  openChart: () async {
                    // Closes the summary, then opens the chart.
                    final opened = await openEmrPatient(context, visit.patientId, notifyNotFound: false);
                    return opened ? null : "This patient is not in your Patients list yet, so the chart can't be opened.";
                  },
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(Icons.info_outline, size: 16, color: ColorManager.blueprime),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  START VISIT DIALOG
  // ══════════════════════════════════════════════════════════════════════════
  void _showStartVisit(EmrPatientVisitModel visit) {
    // FIX: cache the future once per invocation (outside the dialog's
    // builder: closure). showDialog's builder: can be re-invoked multiple
    // times during the dialog's open/close transition animation, and since
    // the future was previously created inline inside that closure, every
    // one of those internal rebuilds fired a fresh network request.
    final visitDataFuture =
        getVisitDataUsingVisitId(context: context, visitId: visit.visitId);
    showDialog<bool>(
      context: context,
      builder: (_) =>  //PendingReviewFormPopup()
          FutureBuilder<VisitPrefillByIdModel>(
        future: visitDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const EmrDialogLoading(width: 400, height: 420, kind: EmrSkeleton.lines, count: 5);
          }
          if (!snapshot.hasData || snapshot.hasError) {
            return Center(
              child: Text(
                'Failed to load visit data!',
                style: TextStyle(color: Colors.grey.shade500),
              ),
            );
          }
          return
              snapshot.data!.pendingAssistantFormIds.isNotEmpty ?
            PendingReviewFormPopup(
            visitId: snapshot.data!.visitId,
            patientId:snapshot.data!.ptId,
            visitData: snapshot.data!,
            allowChangeVisitType: true,
            isLastEpisode: snapshot.data!.isSecoundLastEpisodeVisit ?? false,):
                snapshot.data!.episodeTriggerType == "CALENDAR"?
                snapshot.data!.remainingVisitsCount > 2 ?
                    RecertFormDialog(
                  visitId:  snapshot.data!.visitId,
                  visitData:  snapshot.data!,
                  allowChangeVisitType: true,):
                DischargeVisitTypePopup(
                  visitData: snapshot.data!,
                  allowChangeVisitType: true,
                  onNevigate: () {
                    showDialog(context: context,
                        builder: (_) =>
                            ViewStartVisit(
                              visitData: snapshot.data!,
                              onRefresh: (){},
                            ));
                  },):
          snapshot.data!.isSecoundLastEpisodeVisit == true
              || snapshot.data!.episodeTriggerType == "POSITION"?
          DischargeVisitTypePopup(
            visitData: snapshot.data!,
            allowChangeVisitType: true,
            onNevigate: () {
              showDialog(context: context,
                  builder: (_) =>
                      ViewStartVisit(
                        visitData: snapshot.data!,
                        onRefresh: (){},
                      ));
            },):
          ViewStartVisit(
            visitData: snapshot.data!,
            onRefresh: () => _loadAll(),
            allowChangeVisitType: true,
          );
        },
      ),
    );
  }


  // ══════════════════════════════════════════════════════════════════════════
  //  HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _statCard(
      String title,
      String count,
      Color color,
      String iconAsset,
      VoidCallback onTap,
      ) {
    return InkWell(
      splashColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        clipBehavior: Clip.antiAlias,
        decoration: emrCardDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3, color: color),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: emrT(12.5, FontWeight.w600, color),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (count == '...' || (count != '-' && !_countsLoaded))
                  const EmrShimmer(child: EmrShimmerBox(width: 36, height: 26))
                else
                  Text(
                    count,
                    style: emrT(26, FontWeight.w700, color),
                  ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(0.15),
                  ),
                  child: Image.asset(iconAsset,
                      width: 24, height: 24, color: color),
                ),
              ],
            ),
          ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _alertLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _actionItem(IconData? icon, String label, Color color,
      {String? iconAsset, FontWeight? labelWeight, VoidCallback? onTap}) {
    return InkWell(
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Column(
        children: [
          if (iconAsset == null)
            Icon(icon, size: 18, color: color)
          else
            Image.asset(
              iconAsset,
              width: 18,
              height: 18,
              fit: BoxFit.contain,
              color: onTap == null ? color : null,
              excludeFromSemantics: true,
            ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: color, fontWeight: labelWeight),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(0.05), blurRadius: 4),
      ],
    );
  }
}