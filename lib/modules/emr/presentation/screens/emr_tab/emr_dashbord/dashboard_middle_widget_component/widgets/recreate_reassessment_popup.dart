import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/schedule_visit_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import 'dashboard_summary.dart';
import 'supervision_rules.dart';
import 'upcoming_dashboard_visits.dart';
import 'widgets/patient_calendar_popup.dart';
import 'widgets/recert_reassessment_popup.dart';

const _ink = Color(0xFF686464);
const _teal = Color(0xFF0089B3);
const _blue = Color(0xFF4BB3DB);
const _headerFill = Color(0xFFE8F4F8);
const _divider = Color(0xFFE8E8E8);
const _assignedPatientsCacheKey = 'pat:assigned:all';

/// Supervisory Note in the OASIS form builder (FormDataSupervisoryNote).
const kSupervisoryNoteFormId = 76;
const kSupervisoryNoteSubFormId = 38;
final _dateFormat = DateFormat('MM/dd/yyyy');

enum _VisitTab {
  decisions(
    'Recert/DC Decisions',
    'No recert visits in the dashboard summary.',
    ['Patient Name', 'End of Episode', 'Recert Window', ''],
    [25, 24, 25, 26],
    .83,
    590,
  ),
  reassessments(
    'Upcoming Reassessments',
    'No upcoming reassessments.',
    [
      'Patient Name',
      'Last Assessment Date',
      'Closest Scheduled Visit',
      'Due By Date',
      '',
    ],
    [26, 20, 23, 21, 10],
    .795,
    610,
  ),
  supervisory(
    'Upcoming Supervisory Visits',
    'No upcoming supervisory visits.',
    [
      'Patient Name',
      'Clinician Name',
      'Last Supervisory Date',
      'Due By Date',
      'Closest Scheduled Visit',
      '',
    ],
    [25, 15, 17, 14, 19, 10],
    .875,
    700,
  );

  const _VisitTab(
    this.label,
    this.emptyMessage,
    this.headings,
    this.flex,
    this.widthFraction,
    this.minimumWidth,
  );

  final String label;
  final String emptyMessage;
  final List<String> headings;
  final List<int> flex;
  final double widthFraction;
  final double minimumWidth;

  UpcomingVisitKind? get upcomingKind => switch (this) {
        decisions => null,
        reassessments => UpcomingVisitKind.reassessment,
        supervisory => UpcomingVisitKind.supervisory,
      };
}

class RecertReassessmentPopup extends StatefulWidget {
  const RecertReassessmentPopup({super.key});

  @override
  State<RecertReassessmentPopup> createState() =>
      _RecertReassessmentPopupState();
}

class _RecertReassessmentPopupState extends State<RecertReassessmentPopup> {
  DashboardSummary? _summary =
      EmrDataCache.peek<DashboardSummary>(kDashboardSummaryKey);
  final _patients = <int, AssignedPatientData>{};
  final _visitDetails = <int, Future<VisitDetailsData?>>{};
  late final _today = ClinicTime.today();
  UpcomingDashboardVisits? _calendar;
  bool _loadFailed = false;
  bool _calendarFailed = false;

  /// The signed-in clinician. These rows come from their own calendar, so
  /// they are the one assigned to the closest scheduled visit.
  int _employeeId = 0;

  @override
  void initState() {
    super.initState();
    TokenManager.getEmployeeId().then((id) {
      if (mounted && id != _employeeId) setState(() => _employeeId = id);
    });
    final cached =
        EmrDataCache.peek<List<AssignedPatientData>>(_assignedPatientsCacheKey);
    if (cached != null) _indexPatients(cached);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadSummary();
      _loadCalendar();
      if (EmrDataCache.needsRefresh(_assignedPatientsCacheKey)) {
        _loadPatients();
      }
    });
  }

  void _indexPatients(List<AssignedPatientData> patients) {
    _patients.clear();
    for (final patient in patients) {
      final id = patient.patientId;
      if (id != null && id > 0) _patients[id] = patient;
    }
  }

  Future<void> _loadSummary() async {
    final summary = await getDashboardSummary(context);
    if (!mounted) return;
    setState(() {
      if (summary != null) _summary = summary;
      _loadFailed = _summary == null;
    });
  }

  Future<void> _loadCalendar() async {
    DateTime dayOffset(int days) =>
        DateTime(_today.year, _today.month, _today.day + days);
    final visits = await getClinicianCalendarVisits(
      context: context,
      dateFrom: ClinicTime.ymd(dayOffset(-90)),
      dateTo: ClinicTime.ymd(dayOffset(14)),
    );
    if (!mounted) return;
    setState(() {
      if (visits != null) _calendar = UpcomingDashboardVisits(visits, _today);
      _calendarFailed = visits == null;
    });
  }

  Future<void> _loadPatients() async {
    final patients = await getAssignedPatients(context: context);
    if (mounted && patients != null) {
      EmrDataCache.put(_assignedPatientsCacheKey, patients);
      setState(() => _indexPatients(patients));
    }
  }

  void _openVisit(int id) {
    final nav = context.read<EMRNavigationController>();
    Navigator.of(context).pop();
    nav.passVisitId(id: id);
    nav.openVisit();
  }

  /// Opens the patient's own calendar (all clinicians' visits for that
  /// patient), not the clinician's Calendar page.
  Future<void> _openPatientCalendar(
    UpcomingVisitRow row,
    AssignedPatientData? patient,
    DateTime? lastAssessment,
  ) {
    String first(Iterable<String?> values, bool Function(String) ok) =>
        values.whereType<String>().firstWhere(ok, orElse: () => '');
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => PatientCalendarPopup(
        patientId: row.patientRecord.patientId,
        patientName: first([
          row.patientRecord.patientName,
          row.visit?.patientName,
          patient?.patientName,
        ], (v) => v.isNotEmpty),
        mrn: first([
          row.patientRecord.mrn,
          row.visit?.mrn,
          patient?.mrn?.toString(),
        ], (v) => v.isNotEmpty && v != '0'),
        imgUrl: first([
          row.patientRecord.imgUrl,
          row.visit?.imgUrl,
          patient?.imgUrl,
        ], (v) => v.startsWith('http')),
        // Same as the Due By column: last + 30 days, else the visit booked.
        dueDate:
            lastAssessment?.add(const Duration(days: 30)) ?? row.visit?.from,
        loadVisits: (context, from, to) => getPatientCalendarVisits(
          context: context,
          patientId: row.patientRecord.patientId,
          dateFrom: ClinicTime.ymd(from),
          dateTo: ClinicTime.ymd(to),
        ),
      ),
    );
  }

  /// Document icon in Upcoming Supervisory Visits: opens the Supervisory
  /// Note (form 76) in the OASIS form screen, like every other chart form.
  ///
  /// TODO(backend): there is no patient form record for a freestanding
  /// supervisory note yet, so it opens the form's built-in questions
  /// (patientFormID -1) and the form screen does not save to the server.
  Future<void> _openSupervisoryNote(
    UpcomingVisitRow row,
    AssignedPatientData? patient,
  ) async {
    String first(Iterable<String?> values, bool Function(String) ok) =>
        values.whereType<String>().firstWhere(ok, orElse: () => '');
    final name = first([
      row.patientRecord.patientName,
      row.visit?.patientName,
      patient?.patientName,
    ], (v) => v.isNotEmpty).trim();
    final space = name.indexOf(' ');
    final mrn = first([
      row.patientRecord.mrn,
      row.visit?.mrn,
      patient?.mrn?.toString(),
    ], (v) => v.isNotEmpty && v != '0');
    final section = PatientSubForm(
      formID: kSupervisoryNoteFormId,
      subFormID: kSupervisoryNoteSubFormId,
      subFormName: 'Skilled Nursing Supervisory Visit',
      patientFormID: -1,
      fillStatus: false,
      commentCount: 0,
    );
    final role = await TokenManager.getRole();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => OasisFormMapper(
        appBarString: 'Dashboard',
        userRole: role,
        form: PatientForm(
          formID: kSupervisoryNoteFormId,
          formName: 'Skilled Nursing Supervisory Visit',
          fillStatus: '',
          subForms: [section],
        ),
        subForm: section,
        patient: ChartPatientReferral(
          patientId: row.patientRecord.patientId,
          firstName: space < 0 ? name : name.substring(0, space),
          lastName: space < 0 ? '' : name.substring(space + 1),
          contactNumber: '',
          address: '',
          imageUrl: first([
            row.patientRecord.imgUrl,
            row.visit?.imgUrl,
            patient?.imgUrl,
          ], (v) => v.startsWith('http')),
          gender: null,
          dateOfBirth: ClinicTime.parse(patient?.dob) ?? DateTime.now(),
          chartNo: patient?.mrn ?? int.tryParse(mrn) ?? 0,
          episodes: [],
        ),
      ),
    ));
  }

  Future<void> _showRecert() => showDialog<void>(
        context: context,
        barrierColor: Colors.black26,
        builder: (_) => const RecertPopup(),
      );

  Future<void> _showDischarge(SummaryVisit visit) async {
    // The popup closes with the discharge date once it is saved.
    final dischargedOn = await showDialog<DateTime>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => DischargePopup(
        patientId: visit.patientId,
        visitDate: visit.from,
      ),
    );
    if (dischargedOn == null || !mounted) return;
    // The patient leaves Recert/DC Decisions once discharged.
    _loadSummary();
    _loadCalendar();
    final name = visit.patientName.trim().isEmpty ? 'The patient' : visit.patientName.trim();
    await showDialog<void>(
      context: context,
      builder: (_) => StatusPopup.success(
        '$name has been discharged on ${_dateFormat.format(dischargedOn)}.',
        title: 'Discharged',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = size.width * .816;
    final dialogHeight = size.height * .878;
    final scale = math
        .min(dialogWidth / 972, dialogHeight / 615)
        .clamp(.9, kEmrDialogMaxScale)
        .toDouble();
    final compact = dialogHeight < 460;
    return Dialog(
      alignment: Alignment.center,
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
      ),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: DefaultTabController(
          length: _VisitTab.values.length,
          child: Column(
            children: [
              ColoredBox(
                color: _teal,
                child: SizedBox(
                  height: 38 * scale,
                  child: Row(
                    children: [
                      SizedBox(width: 12 * scale),
                      Expanded(
                        child: Text(
                          'Recerts, Reassessments, Supervisory Visits',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // Same title as every other dashboard dialog (DialogueTemplateNoButtons).
                          style: PopupBlueBarText.customTextStyle(context),
                        ),
                      ),
                      SizedBox(
                        width: 40 * scale,
                        child: IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.close, size: 21 * scale),
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 5 * scale),
                    ],
                  ),
                ),
              ),
              SizedBox(height: compact ? 12 : 35 * scale),
              SizedBox(
                width: 474 * scale,
                child: TabBar(
                  indicatorColor: _teal,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: _teal,
                  unselectedLabelColor: _ink,
                  labelStyle: EmrDialogText.tab(scale),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                  tabs: [
                    for (final tab in _VisitTab.values)
                      Tab(
                        height: 34 * scale,
                        child: Text(tab.label, textAlign: TextAlign.center),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 17 * scale),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final tab in _VisitTab.values) _content(tab, scale),
                  ],
                ),
              ),
              SizedBox(height: compact ? 12 : 60 * scale),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(_VisitTab tab, double scale) {
    final summary = _summary?.recerts ?? const <SummaryVisit>[];
    final kind = tab.upcomingKind;
    final rows = kind == null
        ? [
            for (final visit in summary.where(isRecertDecision))
              UpcomingVisitRow(patientRecord: visit, visit: visit),
          ]
        : (_calendar ?? UpcomingDashboardVisits(const [], _today))
            .patientRows(kind, summary);
    final waitingForSummary = _summary == null && !_loadFailed;
    final waitingForCalendar =
        kind != null && _calendar == null && !_calendarFailed;
    final failed = _loadFailed || (kind != null && _calendarFailed);
    return _VisitTable(
      key: ValueKey(tab),
      tab: tab,
      scale: scale,
      rowCount: rows.length,
      emptyState: waitingForSummary || waitingForCalendar
          ? const EmrTableShimmer(rows: 4, columns: 3)
          : failed
              ? Center(
                  child: TextButton(
                    onPressed: () {
                      if (_loadFailed) _loadSummary();
                      if (kind != null && _calendarFailed) _loadCalendar();
                      setState(() {
                        _loadFailed = false;
                        if (kind != null) _calendarFailed = false;
                      });
                    },
                    child: const Text('Could not load visits. Retry'),
                  ),
                )
              : EmrEmptyState(tab.emptyMessage, icon: Icons.event_available),
      cells: (index) => _cells(tab, rows[index], scale),
    );
  }

  /// The last reassessment / supervisory visit: the later of this
  /// clinician's calendar and the patient's history (any clinician; the
  /// start of care when there is none yet), else the current episode start.
  DateTime? _lastDone(
    UpcomingVisitKind kind,
    UpcomingVisitRow row,
    AssignedPatientData? patient,
  ) {
    final history = _summary?.followUps[row.patientRecord.patientId];
    final fromHistory = switch (kind) {
      UpcomingVisitKind.reassessment => history?.lastReassessmentAt,
      UpcomingVisitKind.supervisory => history?.lastSupervisoryAt,
    };
    final fromCalendar = _calendar?.lastCompleted(kind, row.patientRecord);
    if (fromHistory != null && fromCalendar != null) {
      return fromCalendar.isAfter(fromHistory) ? fromCalendar : fromHistory;
    }
    return fromCalendar ??
        fromHistory ??
        ClinicTime.parse(patient?.currentEpisode?.episodeFrom);
  }

  /// Visit details list the patient's whole care team; only the clinician on
  /// this visit is wanted: the signed-in clinician, else the one whose
  /// discipline matches the visit's. Null (nothing shown) when neither fits.
  VisitClinicianData? _visitClinician(
    List<VisitClinicianData> careTeam,
    String? discipline,
  ) {
    for (final clinician in careTeam) {
      if (_employeeId > 0 && clinician.employeeId == _employeeId) {
        return clinician;
      }
    }
    final wanted = discipline?.trim().toUpperCase() ?? '';
    if (wanted.isEmpty) return null;
    for (final clinician in careTeam) {
      if (clinician.employeeTypeAbbreviation.trim().toUpperCase() == wanted) {
        return clinician;
      }
    }
    return null;
  }

  List<Widget> _cells(_VisitTab tab, UpcomingVisitRow row, double scale) {
    final visit = row.visit;
    final visitId = visit?.visitId ?? 0;
    final patient = _patients[row.patientRecord.patientId];
    final patientCell = _PatientCell(
      row: row,
      patient: patient,
      calendarDiagnosis: visit == null ? null : _calendar?.diagnosis(visit),
      scale: scale,
      onPressed: visitId > 0 ? () => _openVisit(visitId) : null,
    );
    final kind = tab.upcomingKind;
    // The patient's next one, whoever it is booked with (from the server);
    // else the one on this clinician's own calendar.
    final history = _summary?.followUps[row.patientRecord.patientId];
    final next = switch (kind) {
      UpcomingVisitKind.reassessment => history?.nextReassessment,
      UpcomingVisitKind.supervisory => history?.nextSupervisory,
      null => null,
    };
    final scheduled = kind == null
        ? null
        : next?.at ??
            (visit == null
                ? null
                : _calendar?.closestScheduled(kind, visit) ?? visit.from);
    final nextClinician = next == null || next.clinicianName.isEmpty
        ? null
        : VisitClinicianData(
            employeeId: next.employeeId,
            name: next.clinicianName,
            imageUrl: next.clinicianImgUrl,
            phone: '',
            employeeTypeId: 0,
            employeeTypeAbbreviation: next.employeeTypeAbbreviation,
            employeeTypeColor: next.employeeTypeColor,
          );
    final lastCompleted = kind == null ? null : _lastDone(kind, row, patient);
    final closest = _value(
      scheduled == null ? 'Not Available' : _dateFormat.format(scheduled),
      scale,
      color: scheduled == null ? const Color(0xFFBF1010) : _ink,
    );
    final unavailable = _value('—', scale);
    // Due by: the last one + 30 days; with none on record yet, the visit
    // scheduled to do it.
    Widget dueBy(DateTime? last, int days) {
      final due = last?.add(Duration(days: days)) ?? scheduled;
      return _value(
        due == null ? 'Not Available' : _dateFormat.format(due),
        scale,
        color: due != null && due.isBefore(_today)
            ? const Color(0xFFBF1010)
            : _ink,
      );
    }

    switch (tab) {
      case _VisitTab.decisions:
        final episodeEnd =
            ClinicTime.parse(patient?.currentEpisode?.episodeTo) ??
                row.patientRecord.episodeTo;
        final windowTo = row.patientRecord.recertWindowTo ?? episodeEnd;
        final windowFrom = row.patientRecord.recertWindowFrom ??
            windowTo?.subtract(const Duration(days: _recertWindowLeadDays));
        // Only the date the window opens is shown, not the whole range.
        // Was: '${_dateFormat.format(windowFrom)} - ${_dateFormat.format(windowTo)}'
        return [
          patientCell,
          _value(_formatDate(episodeEnd), scale),
          _value(
            windowFrom == null
                ? 'Not Available'
                : _dateFormat.format(windowFrom),
            scale,
            color: windowFrom == null ? const Color(0xFFBF1010) : _ink,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 29 * scale,
            runSpacing: 4,
            children: [
              _DecisionButton(
                  label: 'Recert', scale: scale, onPressed: _showRecert),
              _DecisionButton(
                label: 'Discharge',
                scale: scale,
                onPressed: row.patientRecord.patientId > 0
                    ? () => _showDischarge(row.patientRecord)
                    : null,
              ),
            ],
          ),
        ];
      case _VisitTab.reassessments:
        // The clinician assigned to the closest visit, above its date (same
        // look as the Supervisory tab's Clinician Name column).
        final details = nextClinician == null && scheduled != null && visitId > 0
            ? _visitDetails.putIfAbsent(
                visitId,
                () => getVisitDetails(context, visitId),
              )
            : null;
        return [
          patientCell,
          _value(_formatDate(lastCompleted), scale),
          if (nextClinician != null)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ClinicianCell(
                  clinicians: [nextClinician],
                  scale: scale,
                  centered: true,
                ),
                SizedBox(height: 2 * scale),
                closest,
              ],
            )
          else if (details != null)
            FutureBuilder<VisitDetailsData?>(
              future: details,
              builder: (_, snapshot) {
                final assigned = _visitClinician(
                  snapshot.data?.clinicians ?? const [],
                  visit == null ? null : _calendar?.discipline(visit),
                );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (assigned != null) ...[
                      _ClinicianCell(
                        clinicians: [assigned],
                        scale: scale,
                        centered: true,
                      ),
                      SizedBox(height: 2 * scale),
                    ],
                    closest,
                  ],
                );
              },
            )
          else
            closest,
          dueBy(lastCompleted, 30),
          IconButton(
            tooltip: 'Open Calendar',
            onPressed: () => _openPatientCalendar(row, patient, lastCompleted),
            color: _blue,
            icon: Icon(Icons.date_range_outlined, size: 20 * scale),
          ),
        ];
      case _VisitTab.supervisory:
        // The patient's care team comes with any of their visits: the
        // supervisory one, else (nothing booked yet) the recert that lists
        // the patient.
        final teamVisitId =
            visitId > 0 ? visitId : row.patientRecord.visitId;
        final details = teamVisitId > 0
            ? _visitDetails.putIfAbsent(
                teamVisitId,
                () => getVisitDetails(context, teamVisitId),
              )
            : null;
        return [
          patientCell,
          // A home health aide on the team: only the aide; else the team.
          if (details != null)
            FutureBuilder<VisitDetailsData?>(
              future: details,
              builder: (_, snapshot) {
                final shown =
                    supervisoryClinicians(snapshot.data?.clinicians ?? const []);
                return shown.isEmpty
                    ? unavailable
                    : _ClinicianCell(clinicians: shown, scale: scale);
              },
            )
          else
            unavailable,
          _value(_formatDate(lastCompleted), scale),
          // Due by: the last one + 14 days with a home health aide, else + 30
          // (PTA / LVN / COTA).
          if (details != null)
            FutureBuilder<VisitDetailsData?>(
              future: details,
              builder: (_, snapshot) => dueBy(
                lastCompleted,
                supervisionIntervalDays(snapshot.data?.clinicians ?? const []),
              ),
            )
          else
            dueBy(lastCompleted, 30),
          closest,
          IconButton(
            tooltip: 'Supervisory Visit Note',
            onPressed: row.patientRecord.patientId > 0
                ? () => _openSupervisoryNote(row, patient)
                : null,
            color: _blue,
            icon: Builder(
              builder: (context) => Image.asset(
                'assets/png/Vector.png',
                width: 22 * scale,
                height: 22 * scale,
                fit: BoxFit.contain,
                color: IconTheme.of(context).color,
                semanticLabel: 'Supervisory visit document',
              ),
            ),
          ),
        ];
    }
  }
}

class _VisitTable extends StatefulWidget {
  const _VisitTable({
    super.key,
    required this.tab,
    required this.scale,
    required this.rowCount,
    required this.emptyState,
    required this.cells,
  });

  final _VisitTab tab;
  final double scale;
  final int rowCount;
  final Widget emptyState;
  final List<Widget> Function(int) cells;

  @override
  State<_VisitTable> createState() => _VisitTableState();
}

class _VisitTableState extends State<_VisitTable> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  Widget _columns(List<Widget> cells) => Row(
        children: [
          for (var index = 0; index < cells.length; index++)
            Expanded(
              flex: widget.tab.flex[index],
              child: Center(child: cells[index]),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.maxWidth;
          final preferredWidth = viewport * widget.tab.widthFraction;
          final minimumWidth = widget.tab.minimumWidth * scale;
          final tableWidth =
              preferredWidth < minimumWidth ? minimumWidth : preferredWidth;
          final layoutWidth =
              viewport < tableWidth + 32 ? tableWidth + 32 : viewport;
          final inset = (layoutWidth - tableWidth) / 2;
          final table = Column(
            children: [
              Container(
                width: tableWidth,
                height: 37 * scale,
                decoration: BoxDecoration(
                  color: _headerFill,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: _columns([
                  for (final heading in widget.tab.headings)
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      style: EmrDialogText.header(scale),
                    ),
                ]),
              ),
              Expanded(
                child: widget.rowCount == 0
                    ? Center(
                        child: SizedBox(
                            width: tableWidth, child: widget.emptyState),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: RawScrollbar(
                          controller: _vertical,
                          thumbVisibility: true,
                          interactive: true,
                          thumbColor: widget.tab == _VisitTab.decisions
                              ? _blue
                              : const Color(0xFFD5D5D5),
                          thickness: 5 * scale,
                          radius: const Radius.circular(8),
                          child: ListView.builder(
                            key: PageStorageKey(widget.tab),
                            controller: _vertical,
                            padding: EdgeInsets.fromLTRB(
                              inset - 16,
                              3 * scale,
                              inset - 16,
                              0,
                            ),
                            itemCount: widget.rowCount,
                            itemBuilder: (_, index) => Container(
                              constraints:
                                  BoxConstraints(minHeight: 97 * scale),
                              decoration: const BoxDecoration(
                                border:
                                    Border(bottom: BorderSide(color: _divider)),
                              ),
                              child: _columns(widget.cells(index)),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
          if (layoutWidth == viewport) return table;
          return Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _horizontal,
              child: SizedBox(width: layoutWidth, child: table),
            ),
          );
        },
      ),
    );
  }
}

class _PatientCell extends StatelessWidget {
  const _PatientCell({
    required this.row,
    required this.patient,
    required this.calendarDiagnosis,
    required this.scale,
    required this.onPressed,
  });

  final UpcomingVisitRow row;
  final AssignedPatientData? patient;
  final String? calendarDiagnosis;
  final double scale;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dob = ClinicTime.parse(patient?.dob);
    final now = ClinicTime.today();
    final age = dob == null || dob.isAfter(now)
        ? null
        : now.year -
            dob.year -
            (DateTime(now.year, dob.month, dob.day).isAfter(now) ? 1 : 0);
    final chartDiagnosis = patient?.primaryDiagnosis;
    final diagnosis = chartDiagnosis == null || chartDiagnosis.isEmpty
        ? calendarDiagnosis ?? ''
        : chartDiagnosis;
    final name = [
      row.patientRecord.patientName,
      row.visit?.patientName,
      patient?.patientName,
    ]
        .whereType<String>()
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    final mrn = [
      row.patientRecord.mrn,
      row.visit?.mrn,
      patient?.mrn?.toString(),
    ].whereType<String>().firstWhere(
          (value) => value.isNotEmpty && value != '0',
          orElse: () => '',
        );
    final imgUrl = [
      row.patientRecord.imgUrl,
      row.visit?.imgUrl,
      patient?.imgUrl,
    ].whereType<String>().firstWhere(
          (value) => value.startsWith('http'),
          orElse: () => '',
        );
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: 19 * scale, vertical: 8 * scale),
        child: Row(
          children: [
            EmrAvatar(url: imgUrl, name: name, radius: 20 * scale),
            SizedBox(width: 15 * scale),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: EmrDialogText.name(scale)),
                  if (mrn.isNotEmpty)
                    Text('MRN: $mrn',
                        style: EmrDialogText.detail(scale)),
                  if (dob != null)
                    Text(
                      '${_formatDate(dob)}${age == null ? '' : ' | ${age}y'}',
                      style: EmrDialogText.detail(scale),
                    ),
                  if (diagnosis.isNotEmpty)
                    Text(
                      diagnosis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: EmrDialogText.diagnosis(scale),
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

class _ClinicianCell extends StatelessWidget {
  const _ClinicianCell({
    required this.clinicians,
    required this.scale,
    this.centered = false,
  });

  final List<VisitClinicianData> clinicians;
  final double scale;

  /// Centre avatar + name in the column (Reassessments' Closest Scheduled
  /// Visit) instead of filling it from the left.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    if (clinicians.isEmpty) return _value('—', scale);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final clinician in clinicians)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              mainAxisAlignment:
                  centered ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    EmrAvatar(
                      url: clinician.imageUrl,
                      name: clinician.name,
                      radius: (centered ? 10 : 13) * scale,
                    ),
                    if (clinician.employeeTypeAbbreviation.isNotEmpty)
                      Positioned(
                        right: -5 * scale,
                        bottom: -4 * scale,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Color(
                              (int.tryParse(
                                        clinician.employeeTypeColor
                                            .replaceFirst('#', ''),
                                        radix: 16,
                                      ) ??
                                      _blue.toARGB32()) |
                                  0xFF000000,
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(
                            clinician.employeeTypeAbbreviation,
                            style: _text((centered ? 6 : 7) * scale, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: 8 * scale),
                if (centered)
                  Flexible(
                    child: Text(
                      clinician.name,
                      style: EmrDialogText.cell(scale),
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  Expanded(
                      child: Text(clinician.name, style: EmrDialogText.cell(scale))),
              ],
            ),
          ),
      ],
    );
  }
}

class _DecisionButton extends StatelessWidget {
  const _DecisionButton({
    required this.label,
    required this.scale,
    required this.onPressed,
  });

  final String label;
  final double scale;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: _teal,
          side: BorderSide(color: _blue, width: .65 * scale),
          minimumSize: Size.zero,
          fixedSize: Size(51 * scale, 19 * scale),
          visualDensity: VisualDensity.standard,
          padding: EdgeInsets.symmetric(horizontal: 4 * scale),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(2.5 * scale),
          ),
          alignment: Alignment.center,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 9 * scale,
              height: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
}

/// Days before the episode end its recert window opens (backend RECERT_WINDOW_LEAD_DAYS).
const _recertWindowLeadDays = 4;


String _formatDate(DateTime? date) =>
    date == null ? '—' : _dateFormat.format(date);

Widget _value(String value, double scale, {Color color = _ink}) => Text(value,
    textAlign: TextAlign.center,
    // Plain values are regular; coloured ones (e.g. red "Not Available") are
    // semibold, like the coloured statuses in the auth dialog.
    style: EmrDialogText.cell(scale,
        color: color,
        weight: color == _ink ? FontWeight.w400 : FontWeight.w600));

TextStyle _text(double size,
        {Color color = _ink, FontWeight weight = FontWeight.w600}) =>
    TextStyle(fontSize: size, height: 1.5, color: color, fontWeight: weight);
