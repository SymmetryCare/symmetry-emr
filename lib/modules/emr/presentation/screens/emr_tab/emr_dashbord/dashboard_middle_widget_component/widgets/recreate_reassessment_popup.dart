import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_load.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_miss_visit_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/schedule_visit_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import 'dashboard_summary.dart';
import 'open_visit_form.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'open_emr_patient.dart';
import 'supervision_rules.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'recert_window.dart';
import 'upcoming_dashboard_visits.dart';
import 'visit_type_change.dart';
import 'widgets/patient_calendar_popup.dart';
import 'widgets/patient_visit_move.dart';
import 'widgets/recert_reassessment_popup.dart';

const _ink = Color(0xFF686464);
const _teal = Color(0xFF0089B3);
const _blue = Color(0xFF4BB3DB);
const _headerFill = Color(0xFFE8F4F8);
const _divider = Color(0xFFE8E8E8);

/// Fill of an Upcoming Supervisory Visits row past its Due By date.
const kPastDueRowFill = Color(0xFFFCE9E9);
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
    [24, 15, 16, 14, 19, 12],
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

  /// The date headings, which sort the tab on click.
  static const _dateHeadings = {
    'End of Episode',
    'Recert Window',
    'Last Assessment Date',
    'Last Supervisory Date',
    'Closest Scheduled Visit',
    'Due By Date',
  };

  /// Indexes of [headings] that are dates.
  Set<int> get dateColumns => {
        for (var i = 0; i < headings.length; i++)
          if (_dateHeadings.contains(headings[i])) i,
      };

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

  /// Supervision interval (14 with a home health aide, else 30) per visit
  /// whose care team has loaded, see [_careTeam]. Read synchronously so Due
  /// By and the red past-due row are drawn in the same frame, never later.
  final _supervisionDays = <int, int>{};

  /// Care team per visit whose details have loaded, see [_careTeam]. Read
  /// synchronously so Upcoming Supervisory Visits splits into one row per
  /// supervised clinician as soon as the team is known.
  final _teams = <int, List<VisitClinicianData>>{};
  late final _today = ClinicTime.today();

  /// Date header sort per tab (ascending → descending → off); none = the
  /// order the rows came in.
  final _sorts = <_VisitTab, EmrColumnSort>{};
  UpcomingDashboardVisits? _calendar;
  bool _loadFailed = false;
  bool _calendarFailed = false;

  /// The signed-in clinician. These rows come from their own calendar, so
  /// they are the one assigned to the closest scheduled visit.
  int _employeeId = 0;

  /// The signed-in clinician's Patient Forms menu: their discipline (RN, PT,
  /// ...) picks whom Upcoming Supervisory Visits lists, and its Supervisory
  /// Visit the form the note icon opens. Null until loaded, or when it could
  /// not be (then every aide and assistant, and the nurse's form).
  NewFormsMenu? _formsMenu;

  String? get _supervisor => _formsMenu?.discipline;

  /// Null when the clinician's discipline has no supervisory form: no icon.
  int? get _supervisoryFormId => _formsMenu == null
      ? kSupervisoryNoteFormId
      : supervisoryFormIdIn(_formsMenu!);

  @override
  void initState() {
    super.initState();
    TokenManager.getEmployeeId().then((id) {
      if (mounted && id != _employeeId) setState(() => _employeeId = id);
    });
    final cached =
        EmrDataCache.peek<List<AssignedPatientData>>(_assignedPatientsCacheKey);
    if (cached != null) _indexPatients(cached);
    // The dashboard card loaded the same visits for its counts.
    final calendar =
        EmrDataCache.peek<List<ClinicianCalendarVisitData>>(kRecertCalendarKey);
    if (calendar != null) _calendar = UpcomingDashboardVisits(calendar, _today);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadSummary();
      _loadCalendar();
      FormBuilderManager().getNewFormsMenu(context).then((menu) {
        if (mounted && menu != null) setState(() => _formsMenu = menu);
      });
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
    final visits = await loadRecertCalendar(context, _today);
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
  /// patient), not the clinician's Calendar page. Visits can be rescheduled
  /// there (drag & drop or click) to meet the due date; once it closes after
  /// a move, the lists reload so Closest Scheduled Visit shows the new date.
  Future<bool> _openPatientCalendar(
    UpcomingVisitRow row,
    AssignedPatientData? patient,
    DateTime? lastAssessment, {
    int dueInDays = 30,
    String dueLabel = 'Reassessment Due',
    DateTime? dueDate,
    RecertMoveTarget? recert,
  }) async {
    String first(Iterable<String?> values, bool Function(String) ok) =>
        values.whereType<String>().firstWhere(ok, orElse: () => '');
    var moved = false;
    await showEmrCardDialog<void>(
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
        // Same as the Due By column: last + 30 days (Supervisory: 14 with a
        // home health aide), else the visit booked. Recert: the window's end.
        dueDate: dueDate ??
            followUpDueDate(lastAssessment, dueInDays, row.visit?.from),
        dueLabel: dueLabel,
        recert: recert,
        loadLupa: (context) =>
            loadPatientLupa(context, row.patientRecord.patientId),
        loadVisits: (context, from, to) => getPatientCalendarVisits(
          context: context,
          patientId: row.patientRecord.patientId,
          dateFrom: ClinicTime.ymd(from),
          dateTo: ClinicTime.ymd(to),
        ),
        moveVisit: (context, visit, start, end, reasonId) async {
          final result = await moveVisit(
            context,
            visit.visitId!,
            from: ClinicTime.toWire(start),
            to: ClinicTime.toWire(end),
            reasonId: reasonId,
          );
          return result.success ? null : result.message;
        },
        onVisitMoved: () => moved = true,
        assignToMe: (context, visit) async {
          final result = await assignVisitToMe(context, visit.visitId!);
          return result.success ? null : result.message;
        },
        loadReasons: (context) async => [
          for (final r in await getRescheduleReasonList(context))
            (id: r.rescheduleReasonId, label: r.reason),
        ],
      ),
    );
    if (moved && mounted) {
      _loadSummary();
      _loadCalendar();
    }
    return moved;
  }

  /// Document icon in Upcoming Supervisory Visits: starts (or reopens the
  /// clinician's draft of) a real Supervisory Visit on the patient's current
  /// episode, linked to the supervisory visit, and opens it: the form for the
  /// clinician supervised (LVN 76, PTA 77, COTA 78, HHA 80). Saved and
  /// submitted like any chart form, so it shows in the patient chart.
  Future<void> _openSupervisoryNote(
    UpcomingVisitRow row,
    AssignedPatientData? patient,
    int supervisoryFormId,
  ) async {
    Future<void> fail(String message) => showDialog<void>(
          context: context,
          builder: (_) => EMRFailedPopup(
            title: 'Could not open Supervisory Note',
            message: message,
          ),
        );
    final patientId = row.patientRecord.patientId;
    final visitId = row.visit?.visitId;
    final chartId = patient?.currentEpisode?.chartId ?? 0;
    final episodeId = patient?.currentEpisode?.episodeId ?? 0;
    if (chartId <= 0 || episodeId <= 0) {
      await fail('This patient has no current episode to add the note to.');
      return;
    }
    final formId = await FormBuilderManager().startNewPatientForm(
          context,
          patientID: patientId,
          chartID: chartId,
          episodeID: episodeId,
          formID: supervisoryFormId,
          visitId: visitId != null && visitId > 0 ? visitId : null,
        ) ??
        0;
    if (!mounted) return;
    if (formId <= 0) {
      await fail('The Supervisory Note could not be started. Please try again.');
      return;
    }
    await openVisitForm(
      context,
      patientFormId: formId,
      patientId: patientId,
      visitId: visitId,
      visitType: 'Supervisory',
    );
    if (mounted) _loadSummary();
  }

  /// The recert window of a Recert/DC Decisions row: the server's dates, else
  /// the last 5 days of the patient's current episode.
  RecertWindow? _recertWindowOf(
    SummaryVisit record,
    AssignedPatientData? patient,
  ) =>
      recertWindowFor(
        windowFrom: record.recertWindowFrom,
        windowTo: record.recertWindowTo,
        episodeEnd: _episodeEndOf(record, patient),
      );

  /// The end of the episode a Recert/DC Decisions row is about.
  DateTime? _episodeEndOf(SummaryVisit record, AssignedPatientData? patient) =>
      ClinicTime.parse(patient?.currentEpisode?.episodeTo) ?? record.episodeTo;

  /// Recert on a Recert/DC Decisions row (client call 22 Dec 2026, section
  /// 1.1). Only Recert does this, never Discharge. On Save the patient's
  /// schedule is checked FIRST:
  ///
  /// - Another discipline higher in the RN, PT, OT, ST order already has the
  ///   Recert OASIS in the window, or this discipline has a visit there (its
  ///   last one is the Recert OASIS): Recert is saved.
  /// - No visit in the window: nothing is saved and the patient stays on the
  ///   list (user's choice, 23 Dec 2026). The clinician is asked to move a
  ///   visit into the window or to order more visits; with no visit in or
  ///   near the window to move, Review Schedule says a Physician Order is
  ///   needed first. The typed skilled need is kept for next time, and once
  ///   a visit is moved into the window Recert is saved with it.
  ///
  /// The backend's answer to the save (who has the Recert OASIS) wins when
  /// it sends one: it sees every discipline's decision, the frontend cannot.
  Future<void> _showRecert(SummaryVisit visit) async {
    final patient = _patients[visit.patientId];
    final window = _recertWindowOf(visit, patient);
    RecertPlan? plan;
    final result = await showEmrCardDialog<RecertSaved>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => RecertPopup(
        visitId: visit.visitId,
        initialNeed: _recertDraftNeeds[visit.visitId] ?? '',
        beforeSave: (_) async {
          if (window == null) return true;
          plan = await _recertPlan(visit, window, null);
          return !_needsRecertVisit(plan);
        },
      ),
    );
    if (result == null || !mounted) return;
    final name = visit.patientName.trim().isEmpty ? 'The patient' : visit.patientName.trim();
    if (result.saved) {
      _recertDraftNeeds.remove(visit.visitId);
      await _recertSaved(visit, name, window, plan, result.oasis, result.changes);
      return;
    }
    _recertDraftNeeds[visit.visitId] = result.skilledNeed;
    final missing = plan!;
    final windowLabel = _recertWindowLabel(window!.from, window.to)!;
    final who = missing.discipline.isEmpty ? '' : '${missing.discipline} ';
    final on =
        missing.date == null ? '' : ' on ${_dateFormat.format(missing.date!)}';
    final near = missing.kind == RecertPlanKind.nearWindow;
    const notSaved = 'Recert is not saved yet.';
    final next = await showEmrCardDialog<_RecertNext>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'No Visit in the Recert Window',
        message: near
            ? '$notSaved No ${who}visit for $name is scheduled in the recert '
                'window ($windowLabel), but your ${who}visit$on can be moved '
                'into it. Move it into the window, or submit a physician '
                'order for more visits.'
            : '$notSaved No ${who}visit for $name is scheduled in or near the '
                'recert window ($windowLabel). Move a visit into the window, '
                'or submit a physician order for more visits.',
        icon: Icons.event_busy_rounded,
        showCancel: false,
        secondaryText: 'Physician Order',
        onSecondary: () => Navigator.of(dialogContext).pop(_RecertNext.order),
        confirmText: 'Review Schedule',
        onConfirm: () => Navigator.of(dialogContext).pop(_RecertNext.schedule),
      ),
    );
    if (!mounted || next == null) return;
    var order = next == _RecertNext.order;
    if (!order && !near) {
      // Nothing in or near the window to move (task 1.1.6).
      order = await showEmrCardDialog<bool>(
            context: context,
            builder: (dialogContext) => ConfirmPopup(
              title: 'No Visit to Move',
              message: 'There is no ${who}visit in or near the recert window '
                  '($windowLabel) that can be moved into it. Submit a '
                  'physician order for more visits first.',
              icon: Icons.event_busy_rounded,
              cancelText: 'Close',
              confirmText: 'Physician Order',
              onConfirm: () => Navigator.of(dialogContext).pop(true),
            ),
          ) ==
          true;
      if (!mounted || !order) return;
    }
    if (order) {
      await _startPhysicianOrder(
        visit,
        patient,
        sbarNote: recertVisitNote(
          patientName: name,
          discipline: missing.discipline,
          window: windowLabel,
          skilledNeed: result.skilledNeed,
        ),
      );
      return;
    }
    final moved = await _openPatientCalendar(
      UpcomingVisitRow(patientRecord: visit, visit: visit),
      patient,
      null,
      dueDate: window.to,
      dueLabel: 'Recert Window Ends',
      recert: RecertMoveTarget(
        window: window,
        discipline: missing.discipline,
        suggested: missing.visit,
      ),
    );
    if (moved && mounted) {
      await _saveRecertAfterMove(visit, name, window, result.skilledNeed);
    }
  }

  /// A visit was moved on the patient calendar: if one is now in the recert
  /// window, Recert is saved with the skilled need typed before (the
  /// clinician already pressed Save). Still none: the patient stays listed.
  Future<void> _saveRecertAfterMove(
    SummaryVisit visit,
    String name,
    RecertWindow window,
    String skilledNeed,
  ) async {
    final plan = await _recertPlan(visit, window, null);
    if (!mounted || plan == null) return;
    if (_needsRecertVisit(plan)) {
      // E.g. the server moved the visit off a holiday, out of the window.
      final who = plan.discipline.isEmpty ? '' : '${plan.discipline} ';
      await showEmrCardDialog<void>(
        context: context,
        builder: (_) => StatusPopup.warning(
          'There is still no ${who}visit for $name in the recert window '
          '(${_recertWindowLabel(window.from, window.to)}), so Recert is not '
          'saved yet. Move a visit into the window, or submit a physician '
          'order for more visits.',
          title: 'Recert Not Saved Yet',
        ),
      );
      return;
    }
    final result = await markVisitAsRecert(
      context,
      visitId: visit.visitId,
      skilledNeed: skilledNeed,
    );
    if (!mounted) return;
    if (result.error != null) {
      await showDialog<void>(
        context: context,
        builder: (_) => EMRFailedPopup(
          title: 'Recert not saved',
          message: result.error!,
        ),
      );
      return;
    }
    _recertDraftNeeds.remove(visit.visitId);
    await _recertSaved(visit, name, window, plan, result.oasis, result.changes);
  }

  /// Recert was saved: the patient leaves Recert/DC Decisions, and the
  /// success popup says who does the Recert OASIS, on which visit, and the new
  /// type of the other visits the save changed.
  Future<void> _recertSaved(
    SummaryVisit visit,
    String name,
    RecertWindow? window,
    RecertPlan? plan,
    RecertOasisInfo? server,
    List<VisitTypeChange> changes,
  ) async {
    _loadSummary();
    _loadCalendar();
    if (server != null && window != null) {
      plan = planRecert(const [], window,
          discipline: plan?.discipline, server: server);
    }
    final text = recertSavedText(
      name: name,
      plan: plan,
      changes: changes,
      recertVisitId: server?.visitId,
    );
    await showEmrCardDialog<void>(
      context: context,
      builder: (_) => _decisionSavedPopup('Marked As Recert', text),
    );
  }

  /// The success popup of a decision. With visits listed it stays open until
  /// closed, so the clinician has time to read them.
  Widget _decisionSavedPopup(String title, DecisionSavedText text) =>
      StatusPopup(
        kind: StatusKind.success,
        title: title,
        message: text.message,
        items: text.items,
        autoClose: text.items.isEmpty ? null : Duration.zero,
      );

  /// Who does the Recert OASIS for [visit], see [planRecert]: from the
  /// backend's [server] answer when it sent one, else from the patient's
  /// schedule (all clinicians) from a week before [window] to its end. Null
  /// when the schedule could not be read: then just "Marked As Recert".
  Future<RecertPlan?> _recertPlan(
    SummaryVisit visit,
    RecertWindow window,
    RecertOasisInfo? server,
  ) async {
    final nearFrom =
        window.from.subtract(const Duration(days: kRecertNearDays));
    final from = visit.from;
    final start = from != null && from.isBefore(nearFrom) ? from : nearFrom;
    final end = DateTime(window.to.year, window.to.month, window.to.day + 1);
    final visits = await getPatientCalendarVisits(
      context: context,
      patientId: visit.patientId,
      dateFrom: ClinicTime.ymd(start),
      dateTo: ClinicTime.ymd(end),
    );
    if (visits == null && server == null) return null;
    // The recert visit's own discipline, else the clinician's.
    final own = visits?.where((v) => v.visitId == visit.visitId).firstOrNull;
    final discipline =
        own?.discipline ?? _calendar?.discipline(visit) ?? _supervisor;
    return planRecert(
      visits ?? const [],
      window,
      discipline: discipline,
      ownVisitId: visit.visitId,
      today: _today,
      server: server,
    );
  }

  /// "Physician Order" in the recert prompt: starts a new Physician Order on
  /// the patient's current episode (the form in the clinician's Patient Forms
  /// menu) and opens it, to ask for more visits in the recert window. Its
  /// S-BAR opens with [sbarNote] written in (not saved yet), for the
  /// clinician to review, add frequency and save.
  Future<void> _startPhysicianOrder(
    SummaryVisit visit,
    AssignedPatientData? patient, {
    String sbarNote = '',
  }) async {
    Future<void> fail(String message) => showDialog<void>(
          context: context,
          builder: (_) => EMRFailedPopup(
            title: 'Could not open Physician Order',
            message: message,
          ),
        );
    final menu = _formsMenu ?? await FormBuilderManager().getNewFormsMenu(context);
    if (!mounted) return;
    final formId = menu == null ? null : physicianOrderFormIdIn(menu);
    if (formId == null) {
      await fail('There is no Physician Order form in your Patient Forms menu.');
      return;
    }
    final chartId = patient?.currentEpisode?.chartId ?? 0;
    final episodeId = patient?.currentEpisode?.episodeId ?? 0;
    if (chartId <= 0 || episodeId <= 0) {
      await fail('This patient has no current episode to add the order to.');
      return;
    }
    final patientFormId = await FormBuilderManager().startNewPatientForm(
          context,
          patientID: visit.patientId,
          chartID: chartId,
          episodeID: episodeId,
          formID: formId,
        ) ??
        0;
    if (!mounted) return;
    if (patientFormId <= 0) {
      await fail('The Physician Order could not be started. Please try again.');
      return;
    }
    queueOrderNote(patientFormId, sbarNote, OrderNotePart.recert);
    await openVisitForm(
      context,
      patientFormId: patientFormId,
      patientId: visit.patientId,
      visitType: 'Physician Order',
    );
    if (mounted) _loadSummary();
  }

  Future<void> _showDischarge(SummaryVisit visit) async {
    // The popup closes with the discharge date and the visits it changed.
    final discharged = await showEmrCardDialog<DischargeSaved>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => DischargePopup(
        patientId: visit.patientId,
        visitDate: visit.from,
        visitId: visit.visitId,
        episodeEnd: _episodeEndOf(visit, _patients[visit.patientId]),
      ),
    );
    if (discharged == null || !mounted) return;
    // The discharge is scheduled for a future date, not done yet. The
    // patient leaves Recert/DC Decisions once it is scheduled.
    _loadSummary();
    _loadCalendar();
    final name = visit.patientName.trim().isEmpty ? 'The patient' : visit.patientName.trim();
    await showEmrCardDialog<void>(
      context: context,
      builder: (_) => _decisionSavedPopup('Discharge Scheduled', (
        message:
            '$name will be discharged on ${_dateFormat.format(discharged.date)}.',
        items: [for (final c in discharged.changes) c.label],
      )),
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
                width: dialogWidth,
                // Tab text at the dashboard's size, as the tables.
                child: EmrDialogFullText(
                  scale: scale,
                  // Each title on one line ("Upcoming Supervisory Visits"
                  // wrapped in a third of a fixed 474 px bar): every tab as
                  // wide as its title, the row centred. The app is Material 2,
                  // where TabAlignment.center does nothing for a scrollable
                  // bar, so Center sizes the bar to its tabs and centres it.
                  child: Center(
                  child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  indicatorColor: _teal,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: _teal,
                  unselectedLabelColor: _ink,
                  labelStyle: EmrDialogText.tab(scale),
                  labelPadding: EdgeInsets.symmetric(horizontal: 14 * scale),
                  tabs: [
                    for (final tab in _VisitTab.values)
                      Tab(
                        height: 34 * scale,
                        child: Text(
                          tab.label,
                          maxLines: 1,
                          softWrap: false,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
                ),
                ),
              ),
              SizedBox(height: 17 * scale),
              Expanded(
                // Text at the dashboard's size on smaller screens too.
                child: EmrDialogFullText(
                  scale: scale,
                  child: TabBarView(
                    children: [
                      for (final tab in _VisitTab.values) _content(tab, scale),
                    ],
                  ),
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
    final patientRows = kind == null
        ? [
            // Recerts due in the next 2 weeks (summary + calendar, 1.1.1).
            for (final visit
                in (_calendar ?? UpcomingDashboardVisits(const [], _today))
                    .recertRows(summary))
              UpcomingVisitRow(patientRecord: visit, visit: visit),
          ]
        : (_calendar ?? UpcomingDashboardVisits(const [], _today))
            .patientRows(kind, summary);
    // Supervisory: one row per supervised clinician (a patient with three
    // assistants gets three rows), once the patient's care team is known.
    final rows = tab == _VisitTab.supervisory
        ? supervisoryRows(patientRows, (row) => _teams[_teamVisitId(row)],
            supervisor: _supervisor)
        : [for (final row in patientRows) SupervisoryRow(row, null)];
    final sort = _sorts[tab];
    final shown = sort == null
        ? rows
        : sort.apply(
            rows,
            (r) => _columnDate(tab, sort.column, r.row,
                clinician: r.clinician),
          );
    final waitingForSummary = _summary == null && !_loadFailed;
    final waitingForCalendar =
        kind != null && _calendar == null && !_calendarFailed;
    final failed = _loadFailed || (kind != null && _calendarFailed);
    return _VisitTable(
      key: ValueKey(tab),
      tab: tab,
      scale: scale,
      rowCount: shown.length,
      sort: sort,
      onSort: (column) => setState(() {
        final next = EmrColumnSort.next(_sorts[tab], column);
        if (next == null) {
          _sorts.remove(tab);
        } else {
          _sorts[tab] = next;
        }
      }),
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
      cells: (index) =>
          _cells(tab, shown[index].row, scale, clinician: shown[index].clinician),
      overdue: (index) =>
          _rowPastDue(tab, shown[index].row, clinician: shown[index].clinician),
    );
  }

  /// The date a row shows in [tab]'s date [column], worked out as in
  /// [_cells], for the header sort. Null = "Not Available" (sorted last).
  DateTime? _columnDate(
    _VisitTab tab,
    int column,
    UpcomingVisitRow row, {
    VisitClinicianData? clinician,
  }) {
    final patient = _patients[row.patientRecord.patientId];
    final heading = tab.headings[column];
    final kind = tab.upcomingKind;
    if (kind == null) {
      final episodeEnd =
          ClinicTime.parse(patient?.currentEpisode?.episodeTo) ??
              row.patientRecord.episodeTo;
      if (heading == 'End of Episode') return episodeEnd;
      return _recertWindowOf(row.patientRecord, patient)?.from;
    }
    final last = _lastFor(kind, row, patient, clinician);
    final scheduled = _scheduled(kind, row);
    return switch (heading) {
      'Closest Scheduled Visit' => scheduled,
      'Due By Date' => _dueBy(kind, row, clinician, last, scheduled),
      _ => last,
    };
  }

  /// The server's due item for a row (plan 4.2): a reassessment row's
  /// discipline, a supervisory row's supervised clinician. Null when it has
  /// none: the row works its dates out as before.
  SummaryDue? _serverDue(
    UpcomingVisitKind kind,
    UpcomingVisitRow row,
    VisitClinicianData? clinician,
  ) {
    final items =
        _summary?.followUps[row.patientRecord.patientId]?.supervision ??
            const <SummaryDue>[];
    if (items.isEmpty) return null;
    final reassessment = kind == UpcomingVisitKind.reassessment;
    final visit = row.visit;
    return serverDueFor(
      items,
      reassessment: reassessment,
      discipline: reassessment
          ? (visit == null ? null : _calendar?.discipline(visit))
          : clinician?.employeeTypeAbbreviation,
    );
  }

  /// Last Assessment / Supervisory Date: the visit that reset the server's
  /// clock (with none yet, the episode start), else as before.
  DateTime? _lastFor(
    UpcomingVisitKind kind,
    UpcomingVisitRow row,
    AssignedPatientData? patient,
    VisitClinicianData? clinician,
  ) {
    final due = _serverDue(kind, row, clinician);
    if (due == null) return _lastDone(kind, row, patient);
    return due.lastAt ??
        _summary?.followUps[row.patientRecord.patientId]?.episodeFrom ??
        ClinicTime.parse(patient?.currentEpisode?.episodeFrom);
  }

  /// Due By: the server's (an assistant's visit never resets a therapy
  /// reassessment; aide-only supervision is 60 days), else the last one + 30
  /// days (supervisory: the clinician's interval) or the visit booked.
  DateTime? _dueBy(
    UpcomingVisitKind kind,
    UpcomingVisitRow row,
    VisitClinicianData? clinician,
    DateTime? last,
    DateTime? scheduled,
  ) =>
      _serverDue(kind, row, clinician)?.dueAt ??
      followUpDueDate(
        last,
        kind == UpcomingVisitKind.supervisory
            ? _rowInterval(row, clinician)
            : 30,
        scheduled,
      );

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

  /// The patient's next one, whoever it is booked with (from the server).
  SummaryNextVisit? _next(UpcomingVisitKind? kind, UpcomingVisitRow row) {
    final history = _summary?.followUps[row.patientRecord.patientId];
    return switch (kind) {
      UpcomingVisitKind.reassessment => history?.nextReassessment,
      UpcomingVisitKind.supervisory => history?.nextSupervisory,
      null => null,
    };
  }

  /// Closest Scheduled Visit: the server's next one, else the one on this
  /// clinician's own calendar.
  DateTime? _scheduled(UpcomingVisitKind? kind, UpcomingVisitRow row) {
    if (kind == null) return null;
    final visit = row.visit;
    return _next(kind, row)?.at ??
        (visit == null
            ? null
            : _calendar?.closestScheduled(kind, visit) ?? visit.from);
  }

  /// A visit's details (its care team), fetched once. When they arrive the
  /// supervision interval is stored in [_supervisionDays] and the table
  /// redraws, so Due By and the row colour update together.
  Future<VisitDetailsData?> _careTeam(int visitId) =>
      _visitDetails.putIfAbsent(visitId, () {
        final future = getVisitDetails(context, visitId);
        future.then((details) {
          final team = details?.clinicians ?? const <VisitClinicianData>[];
          if (!mounted) return;
          setState(() {
            _supervisionDays[visitId] = supervisionIntervalDays(team);
            _teams[visitId] = team;
          });
        }, onError: (_) {
          // Care team unknown: the 30-day rule stays.
        });
        return future;
      });

  /// The visit whose care team a supervisory row uses: its own visit, else
  /// (nothing booked yet) the recert that lists the patient. 0 = none.
  static int _teamVisitId(UpcomingVisitRow row) {
    final visitId = row.visit?.visitId ?? 0;
    return visitId > 0 ? visitId : row.patientRecord.visitId;
  }

  /// Supervisory interval for a row: 14 days with a home health aide on the
  /// team, else 30 (also while the team is still loading).
  int _supervisionInterval(int teamVisitId) =>
      _supervisionDays[teamVisitId] ?? 30;

  /// Supervisory interval for a row: its clinician's (14 for a home health
  /// aide, else 30), else the patient's while the team is loading.
  int _rowInterval(UpcomingVisitRow row, VisitClinicianData? clinician) =>
      clinician != null
          ? supervisionIntervalFor(clinician)
          : _supervisionInterval(_teamVisitId(row));

  /// Whether the row is past its Due By date; the whole row is then
  /// highlighted red. Worked out from the same values as the Due By cell,
  /// synchronously, so the red row appears with the rest of the row.
  bool _rowPastDue(
    _VisitTab tab,
    UpcomingVisitRow row, {
    VisitClinicianData? clinician,
  }) {
    final kind = tab.upcomingKind;
    if (kind == null) return false;
    final last = _lastFor(
        kind, row, _patients[row.patientRecord.patientId], clinician);
    return isPastDue(
        _dueBy(kind, row, clinician, last, _scheduled(kind, row)), _today);
  }

  /// A row's cells. [clinician] is the one supervised clinician of an
  /// Upcoming Supervisory Visits row (null while the care team loads).
  List<Widget> _cells(
    _VisitTab tab,
    UpcomingVisitRow row,
    double scale, {
    VisitClinicianData? clinician,
  }) {
    final visit = row.visit;
    final visitId = visit?.visitId ?? 0;
    final patient = _patients[row.patientRecord.patientId];
    // A PT / OT / ST reassessment of the nurse's patient: read-only, its
    // therapist shown over Closest Scheduled Visit.
    final teamVisit = visitId > 0 ? _calendar?.visit(visitId) : null;
    final isTeamVisit = teamVisit?.teamVisit == true;
    final patientCell = _PatientCell(
      row: row,
      patient: patient,
      calendarDiagnosis: visit == null ? null : _calendar?.diagnosis(visit),
      scale: scale,
      onPressed: visitId > 0 && !isTeamVisit ? () => _openVisit(visitId) : null,
    );
    final kind = tab.upcomingKind;
    final next = _next(kind, row);
    final scheduled = _scheduled(kind, row);
    final teamClinician = isTeamVisit && (teamVisit!.clinicianName ?? '').isNotEmpty
        ? VisitClinicianData(
            employeeId: 0,
            name: teamVisit.clinicianName!,
            imageUrl: '',
            phone: '',
            employeeTypeId: 0,
            employeeTypeAbbreviation: teamVisit.discipline ?? '',
            employeeTypeColor: teamVisit.disciplineColor ?? '',
          )
        : null;
    final nextClinician = next == null || next.clinicianName.isEmpty
        ? teamClinician
        : VisitClinicianData(
            employeeId: next.employeeId,
            name: next.clinicianName,
            imageUrl: next.clinicianImgUrl,
            phone: '',
            employeeTypeId: 0,
            employeeTypeAbbreviation: next.employeeTypeAbbreviation,
            employeeTypeColor: next.employeeTypeColor,
          );
    final lastCompleted =
        kind == null ? null : _lastFor(kind, row, patient, clinician);
    // Red when nothing is booked, or what is booked falls after Due By (it
    // can be moved earlier from the calendar icon).
    final rowDue = kind == null
        ? null
        : _dueBy(kind, row, clinician, lastCompleted, scheduled);
    final afterDue = scheduled != null &&
        rowDue != null &&
        !onOrBeforeDue(scheduled, rowDue);
    final closestDate = _value(
      scheduled == null ? 'Not Available' : _dateFormat.format(scheduled),
      scale,
      color: scheduled == null || afterDue ? const Color(0xFFBF1010) : _ink,
    );
    final Widget closest = afterDue
        ? Tooltip(message: 'Scheduled after the due date', child: closestDate)
        : closestDate;
    final unavailable = _value('—', scale);
    // Due by: the server's date for the row, else the last one + 30 days
    // (supervisory: the clinician's interval) or the visit booked.
    Widget dueBy() {
      final due = rowDue;
      return _value(
        due == null ? 'Not Available' : _dateFormat.format(due),
        scale,
        color: isPastDue(due, _today) ? const Color(0xFFBF1010) : _ink,
      );
    }

    // Closest Scheduled Visit: the clinician assigned to that visit above
    // its date, e.g. "Jackie PTA" over "12/04/2026".
    final closestDetails =
        nextClinician == null && scheduled != null && visitId > 0
            ? _careTeam(visitId)
            : null;
    Widget withClinician(VisitClinicianData clinician) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ClinicianCell(
              clinicians: [clinician],
              scale: scale,
              centered: true,
            ),
            SizedBox(height: 2 * scale),
            closest,
          ],
        );
    final Widget closestCell;
    if (nextClinician != null) {
      closestCell = withClinician(nextClinician);
    } else if (closestDetails != null) {
      closestCell = FutureBuilder<VisitDetailsData?>(
        future: closestDetails,
        builder: (_, snapshot) {
          final assigned = _visitClinician(
            snapshot.data?.clinicians ?? const [],
            visit == null ? null : _calendar?.discipline(visit),
          );
          return assigned == null ? closest : withClinician(assigned);
        },
      );
    } else {
      closestCell = closest;
    }

    switch (tab) {
      case _VisitTab.decisions:
        final episodeEnd = _episodeEndOf(row.patientRecord, patient);
        // The recert window is a range: the last days of the episode.
        final range = _recertWindowOf(row.patientRecord, patient);
        final window =
            range == null ? null : _recertWindowLabel(range.from, range.to);
        return [
          patientCell,
          _value(_formatDate(episodeEnd), scale),
          _value(
            window ?? 'Not Available',
            scale,
            color: window == null ? const Color(0xFFBF1010) : _ink,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 29 * scale,
            runSpacing: 4,
            children: [
              _DecisionButton(
                  label: 'Recert',
                  scale: scale,
                  onPressed: row.patientRecord.visitId > 0
                      ? () => _showRecert(row.patientRecord)
                      : null),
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
        return [
          patientCell,
          _value(_formatDate(lastCompleted), scale),
          closestCell,
          dueBy(),
          IconButton(
            tooltip: 'Open Calendar',
            onPressed: () => _openPatientCalendar(row, patient, lastCompleted,
                dueDate: rowDue),
            color: _blue,
            icon: Icon(Icons.date_range_outlined, size: 20 * scale),
          ),
        ];
      case _VisitTab.supervisory:
        // The patient's care team comes with any of their visits: the
        // supervisory one, else (nothing booked yet) the recert that lists
        // the patient.
        final teamVisitId = _teamVisitId(row);
        final details = teamVisitId > 0 ? _careTeam(teamVisitId) : null;
        // The form follows who is supervised (an aide: the HHA Supervisory
        // Assessment); the signed-in clinician's own until the row has one.
        final supervisoryFormId =
            supervisoryFormForClinician(clinician, _supervisoryFormId);
        return [
          patientCell,
          // One supervised clinician per row; while the care team loads, the
          // patient's row lists who it will split into.
          if (clinician != null)
            _ClinicianCell(clinicians: [clinician], scale: scale)
          else if (details != null)
            FutureBuilder<VisitDetailsData?>(
              future: details,
              builder: (_, snapshot) {
                final shown =
                    supervisoryClinicians(snapshot.data?.clinicians ?? const [],
                        supervisor: _supervisor);
                return shown.isEmpty
                    ? unavailable
                    : _ClinicianCell(clinicians: shown, scale: scale);
              },
            )
          else
            unavailable,
          _value(_formatDate(lastCompleted), scale),
          // Due by: the server's for the supervised clinician (aide 14 days,
          // aide-only 60, PTA / LVN / COTA 30); same as the red past-due row.
          dueBy(),
          closestCell,
          // Note and the patient's calendar side by side (the calendar as in
          // Reassessments), so a clinician can check the schedule near Due By.
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Only a discipline with a supervisory form (RN, PT, OT, ST).
              if (supervisoryFormId != null)
              IconButton(
                tooltip: 'Supervisory Visit Note',
                constraints: BoxConstraints.tightFor(
                    width: 36 * scale, height: 36 * scale),
                padding: EdgeInsets.zero,
                onPressed: row.patientRecord.patientId > 0
                    ? () => _openSupervisoryNote(row, patient, supervisoryFormId)
                    : null,
                color: _blue,
                // The original document icon as an SVG. Its viewBox is square
                // with Material-style padding, so at 20 it sits level with
                // and matches the calendar icon beside it.
                // Was: Image.asset('assets/png/Vector.png', 22 x 22).
                icon: Builder(
                  builder: (context) => SvgPicture.asset(
                    'assets/svg/supervisory_note_icon.svg',
                    width: 20 * scale,
                    height: 20 * scale,
                    colorFilter: ColorFilter.mode(
                      IconTheme.of(context).color ?? _blue,
                      BlendMode.srcIn,
                    ),
                    semanticsLabel: 'Supervisory visit document',
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Open Calendar',
                constraints: BoxConstraints.tightFor(
                    width: 36 * scale, height: 36 * scale),
                padding: EdgeInsets.zero,
                onPressed: () async {
                  // Due By in the calendar matches the column: 14 days for
                  // a home health aide, else 30.
                  if (clinician == null && details != null) {
                    try {
                      await details;
                    } catch (_) {}
                  }
                  final days = _rowInterval(row, clinician);
                  if (!mounted) return;
                  await _openPatientCalendar(
                    row,
                    patient,
                    lastCompleted,
                    dueInDays: days,
                    dueLabel: 'Supervisory Due',
                    dueDate: _serverDue(UpcomingVisitKind.supervisory, row,
                            clinician)
                        ?.dueAt,
                  );
                },
                color: _blue,
                icon: Icon(Icons.date_range_outlined, size: 20 * scale),
              ),
            ],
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
    required this.sort,
    required this.onSort,
    this.overdue,
  });

  final _VisitTab tab;

  /// The tab's date sort (its arrow shows), or null.
  final EmrColumnSort? sort;

  /// A date heading was clicked (its column index).
  final ValueChanged<int> onSort;
  final double scale;
  final int rowCount;
  final Widget emptyState;
  final List<Widget> Function(int) cells;

  /// Whether a row is past due; true paints the whole row [kPastDueRowFill].
  final bool Function(int)? overdue;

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
                  for (var i = 0; i < widget.tab.headings.length; i++)
                    widget.tab.dateColumns.contains(i)
                        ? EmrSortableHeading(
                            label: widget.tab.headings[i],
                            style: EmrDialogText.header(scale),
                            ascending: widget.sort?.on(i),
                            iconSize: 13 * scale,
                            onTap: () {
                              if (_vertical.hasClients) _vertical.jumpTo(0);
                              widget.onSort(i);
                            },
                          )
                        : Text(
                            widget.tab.headings[i],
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
                        child: EmrScrollbar(
                          controller: _vertical,
                          scale: scale,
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
                            itemBuilder: (_, index) {
                              Widget row(bool pastDue) => Container(
                                    constraints:
                                        BoxConstraints(minHeight: 97 * scale),
                                    decoration: BoxDecoration(
                                      color:
                                          pastDue ? kPastDueRowFill : null,
                                      border: const Border(
                                        bottom: BorderSide(color: _divider),
                                      ),
                                    ),
                                    child: _columns(widget.cells(index)),
                                  );
                              return row(
                                  widget.overdue?.call(index) ?? false);
                            },
                          ),
                        ),
                      ),
              ),
            ],
          );
          if (layoutWidth == viewport) return table;
          return EmrScrollbar(
            controller: _horizontal,
            scale: scale,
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
            // Photo and name open the patient's chart; the rest of the
            // cell opens the visit.
            EmrPatientTap(
              patientId: row.patientRecord.patientId,
              child: EmrAvatar(url: imgUrl, name: name, radius: 20 * scale),
            ),
            SizedBox(width: 15 * scale),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmrPatientTap(
                    patientId: row.patientRecord.patientId,
                    child: Text(name, style: EmrDialogText.name(scale)),
                  ),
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

/// The clinician's visits the Reassessments and Supervisory tabs are built
/// from (90 days back, 14 ahead). The dashboard card counts from them too,
/// so they are cached under [kRecertCalendarKey].
const kRecertCalendarKey = 'dash:recert-calendar';

Future<List<ClinicianCalendarVisitData>?> loadRecertCalendar(
    BuildContext context, DateTime today) async {
  DateTime dayOffset(int days) =>
      DateTime(today.year, today.month, today.day + days);
  final dateFrom = ClinicTime.ymd(dayOffset(-90));
  final dateTo = ClinicTime.ymd(dayOffset(14));
  // A nurse does no reassessments: their patients' PT / OT / ST ones are
  // listed (read-only) so Upcoming Reassessments is not always empty.
  final results = await Future.wait([
    getClinicianCalendarVisits(context: context, dateFrom: dateFrom, dateTo: dateTo),
    getTeamReassessments(context: context, dateFrom: dateFrom, dateTo: dateTo),
  ]);
  final own = results[0];
  if (own == null) return null;
  final visits = withTeamVisits(own, results[1]);
  EmrDataCache.put(kRecertCalendarKey, visits);
  return visits;
}

/// What the clinician picked in the "No Visit in the Recert Window" prompt.
enum _RecertNext { schedule, order }

/// The skilled need typed per recert visit whose Save was stopped (no visit
/// in the window), so Mark As Recert starts from it next time. Kept for the
/// browser session, also when the dashboard popup is closed and reopened.
final _recertDraftNeeds = <int, String>{};

/// No visit in the recert window: Recert is not saved yet.
bool _needsRecertVisit(RecertPlan? plan) =>
    plan?.kind == RecertPlanKind.nearWindow ||
    plan?.kind == RecertPlanKind.noVisit;


/// The Recert Window cell: "01/09/2027 - 01/13/2027", or null when the
/// episode end isn't known.
String? _recertWindowLabel(DateTime? from, DateTime? to) {
  if (from == null || to == null) return null;
  return '${_dateFormat.format(from)} - ${_dateFormat.format(to)}';
}

String _formatDate(DateTime? date) =>
    date == null ? '—' : _dateFormat.format(date);

Widget _value(String value, double scale, {Color color = _ink}) => Text(value,
    textAlign: TextAlign.center,
    style: EmrDialogText.cell(scale, color: color));

TextStyle _text(double size,
        {Color color = _ink, FontWeight weight = FontWeight.w600}) =>
    TextStyle(fontSize: size, height: 1.5, color: color, fontWeight: weight);
