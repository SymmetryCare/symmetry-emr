import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/timesheet_tab_manager/timesheet_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

import 'authorization_status_table.dart';
import 'late_doc_visit_note.dart';
import 'late_documentation_view.dart';

export 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';

const String kDashboardSummaryKey = 'dash:summary';

/// Loads the summary (null when the call fails) and keeps it in [EmrDataCache].
Future<DashboardSummary?> getDashboardSummary(BuildContext context) async {
  try {
    final response = await Api(context).get(path: '/patient-visits/clinician/dashboard-summary');
    if (response.statusCode == 200 && response.data is Map) {
      final s = DashboardSummary.fromJson((response.data as Map).cast<String, dynamic>());
      EmrDataCache.put(kDashboardSummaryKey, s);
      return s;
    }
  } catch (e) {
    debugPrint('getDashboardSummary: $e');
  }
  return null;
}

// ── The popup shared by the four cards ───────────────────────────────────────

enum SummaryKind { recerts, authorization, lateDocumentation, pendingDocumentation }

class SummaryPopup extends StatefulWidget {
  const SummaryPopup({super.key, required this.kind});
  final SummaryKind kind;

  @override
  State<SummaryPopup> createState() => _SummaryPopupState();
}

class _SummaryPopupState extends State<SummaryPopup> {
  DashboardSummary? _summary = EmrDataCache.peek<DashboardSummary>(kDashboardSummaryKey);
  bool _failed = false;
  Future<List<AssignedPatientData>?>? _assignedPatients;

  String get _title => switch (widget.kind) {
        SummaryKind.recerts => 'Recerts, Reassessments, Supervisory Visits',
        SummaryKind.authorization => 'Patients Waiting For Auth',
        SummaryKind.lateDocumentation => 'Late Documentation',
        SummaryKind.pendingDocumentation => 'Pending Documentation',
      };

  @override
  void initState() {
    super.initState();
    // What the card loaded is shown at once; a fresh copy comes behind it.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final s = await getDashboardSummary(context);
      if (!mounted) return;
      setState(() {
        if (s != null) _summary = s;
        _failed = s == null && _summary == null;
      });
    });
  }

  Future<List<AssignedPatientData>?> _loadAssignedPatients() async {
    final cached = EmrDataCache.peek<List<AssignedPatientData>>('pat:assigned:all');
    return cached ?? await getAssignedPatients(context: context, statusFilter: 'all');
  }

  void _openVisit(int id) {
    Navigator.of(context).pop();
    final nav = context.read<EMRNavigationController>();
    nav.passVisitId(id: id);
    nav.openVisit();
  }

  /// Late / Pending Documentation row: opens the visit note over this popup,
  /// so Back returns to the list.
  void _openLateNote(int id, List<SummaryVisit> visits, List<AssignedPatientData>? patients) {
    final visit = visits.where((v) => v.visitId == id).firstOrNull;
    if (visit == null) return;
    final patient = patients?.where((p) => p.patientId == visit.patientId).firstOrNull;
    openLateDocumentationNote(context, visit: visit, patient: patient);
  }

  /// Opens the patient the way the Patients tab does (needs the patient's
  /// chart and episode, which the Patients list has).
  Future<void> _openPatient(int patientId) async {
    final nav = context.read<EMRNavigationController>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    var patients = await (_assignedPatients ??= _loadAssignedPatients());
    if (!mounted) return;
    if (patients == null) {
      patients = await (_assignedPatients = _loadAssignedPatients());
      if (!mounted) return;
    }
    AssignedPatientData? p;
    for (final x in patients ?? const <AssignedPatientData>[]) {
      if (x.patientId == patientId) p = x;
    }
    final ep = p?.currentEpisode;
    if (p == null || ep?.chartId == null || ep?.episodeId == null) {
      messenger?.showSnackBar(const SnackBar(content: Text('This patient is not in your Patients list.')));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    final pairs = [
      [const Color(0xFFF3E5F5), const Color(0xFF6A1B9A)],
      [const Color(0xFFE3F2FD), const Color(0xFF1565C0)],
      [const Color(0xFFE8F5E9), const Color(0xFF2E7D32)],
      [const Color(0xFFFFF3E0), const Color(0xFFE65100)],
      [const Color(0xFFFCE4EC), const Color(0xFFC62828)],
    ];
    final pair = pairs[(p.patientId ?? 0) % pairs.length];
    final physician = p.physician;
    nav.openPatientDetail(EMRSelectedPatient(
      patientId: p.patientId ?? 0,
      name: p.patientName ?? '',
      initials: EmrAvatar.initialsOf(p.patientName ?? ''),
      avatarBgValue: pair[0].toARGB32(),
      avatarTextValue: pair[1].toARGB32(),
      mrn: p.mrn?.toString() ?? '—',
      episode: 'Ch ${ep!.chartId} Ep ${ep.episodeId}',
      physician: (physician?.name?.isNotEmpty == true && physician?.contact?.isNotEmpty == true)
          ? '${physician!.name} | ${physician.contact}'
          : '--',
      diagnosis: p.primaryDiagnosis ?? '',
      insurance: p.insurance ?? '',
      authorization: (p.authStatus?.isAuthorized ?? false) ? 'A' : 'N',
      status: p.patientStatus ?? '',
      chartId: ep.chartId!,
      episodeId: ep.episodeId!,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.of(context).size.height - 240).clamp(240.0, 900.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 200),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        title: _title,
        color: switch (widget.kind) {
          SummaryKind.authorization => AuthorizationStatusTable.headerColor,
          SummaryKind.lateDocumentation => LateDocumentationView.headerColor,
          SummaryKind.pendingDocumentation => LateDocumentationView.headerColor,
          _ => null,
        },
        expandedBody: widget.kind == SummaryKind.pendingDocumentation
            ? Padding(
                padding: const EdgeInsets.fromLTRB(9, 17, 21, 12),
                child: _content(),
              )
            : null,
        body: widget.kind == SummaryKind.pendingDocumentation ? const [] : [
          const SizedBox(height: 8),
          SizedBox(height: height, child: _content()),
        ],
      ),
    );
  }

  Widget _content() {
    final s = _summary;
    if (s == null) {
      if (_failed) return const EmrEmptyState('Could not load this list.', icon: Icons.cloud_off_outlined);
      return const EmrTableShimmer(rows: 6, columns: 2);
    }
    switch (widget.kind) {
      case SummaryKind.recerts:
        return _visitList(s.recerts, 'No recerts, reassessments or supervisory visits coming up.', due: false);
      case SummaryKind.lateDocumentation:
        return FutureBuilder<List<AssignedPatientData>?>(
          future: s.late.isEmpty ? null : (_assignedPatients ??= _loadAssignedPatients()),
          builder: (_, snapshot) => LateDocumentationView(
            visits: s.late,
            patients: snapshot.data ?? const [],
            loadPendingVisits: (date) => getPendingVisitsPopup(context, date),
            // Opens the visit note, not Visit Details (static form for now,
            // see TODO(backend) in late_doc_visit_note.dart).
            onOpenVisit: (id) => _openLateNote(id, s.late, snapshot.data),
            dueLabel: _dueText,
          ),
        );
      case SummaryKind.pendingDocumentation:
        return FutureBuilder<List<AssignedPatientData>?>(
          future: s.pending.isEmpty ? null : (_assignedPatients ??= _loadAssignedPatients()),
          builder: (_, snapshot) => LateDocumentationView.pending(
            visits: s.pending,
            patients: snapshot.data ?? const [],
            loadPendingVisits: (date) => getPendingVisitsPopup(context, date),
            // Same as Late Documentation: the visit note, not Visit Details.
            onOpenVisit: (id) => _openLateNote(id, s.pending, snapshot.data),
            dueLabel: _dueText,
          ),
        );
      case SummaryKind.authorization:
        return _authList(s.authorization);
    }
  }

  Widget _visitList(List<SummaryVisit> rows, String empty, {required bool due}) {
    if (rows.isEmpty) return EmrEmptyState(empty, icon: Icons.check_circle_outline);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      itemCount: rows.length,
      itemBuilder: (_, i) {
        final v = rows[i];
        return _Row(
          onTap: () => _openVisit(v.visitId),
          avatarUrl: v.imgUrl,
          name: v.patientName,
          sub: v.mrn.isEmpty ? null : 'MRN ${v.mrn}',
          chip: v.visitType.isEmpty ? null : EmrChip(v.visitType, EmrC.brand),
          line1: _when(v.from, v.to),
          line2: due ? _dueText(v.dueAt) : null,
          line2Color: due && v.dueAt != null && v.dueAt!.isBefore(ClinicTime.now()) ? EmrC.missed : EmrC.onTheWay,
        );
      },
    );
  }

  Widget _authList(List<SummaryAuth> rows) {
    return FutureBuilder<List<AssignedPatientData>?>(
      future: rows.isEmpty ? null : (_assignedPatients ??= _loadAssignedPatients()),
      builder: (_, snapshot) => AuthorizationStatusTable(
        rows: rows,
        patients: snapshot.data ?? const [],
        onOpenPatient: (row) => _openPatient(row.patientId),
      ),
    );
  }

  static String _when(DateTime? from, DateTime? to) {
    if (from == null) return '--';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final day = '${m[from.month - 1]} ${from.day}, ${from.year}';
    return '$day  ${ClinicTime.time12(from)}${to == null ? '' : ' - ${ClinicTime.time12(to)}'}';
  }

  static String _span(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes.clamp(1, 59)} min';
    if (d.inHours < 24) return '${d.inHours} h ${d.inMinutes % 60} min';
    return '${d.inDays} d ${d.inHours % 24} h';
  }

  static String? _dueText(DateTime? due) {
    if (due == null) return null;
    final now = ClinicTime.now();
    return due.isBefore(now) ? 'Overdue by ${_span(now.difference(due))}' : 'Due in ${_span(due.difference(now))}';
  }
}

/// A RIS-style row card: photo, name and MRN, a chip, and one or two lines.
class _Row extends StatelessWidget {
  const _Row({
    required this.onTap,
    required this.avatarUrl,
    required this.name,
    this.sub,
    this.chip,
    required this.line1,
    this.line2,
    this.line2Color = EmrC.ink3,
  });

  final VoidCallback onTap;
  final String avatarUrl;
  final String name;
  final String? sub;
  final Widget? chip;
  final String line1;
  final String? line2;
  final Color line2Color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: emrRowCardDecoration(),
        child: Row(children: [
          EmrAvatar(url: avatarUrl, name: name, radius: 22),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(14, FontWeight.w700)),
              if (sub != null) Text(sub!, style: emrT(12, FontWeight.w500, EmrC.ink3)),
            ]),
          ),
          if (chip != null) ...[chip!, const SizedBox(width: 12)],
          Expanded(
            flex: 3,
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(line1, maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(12.5, FontWeight.w500, EmrC.ink2)),
              if (line2 != null) Text(line2!, style: emrT(12, FontWeight.w700, line2Color)),
            ]),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, size: 20, color: EmrC.ink3),
        ]),
      ),
    );
  }
}
