import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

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
      final s = await getDashboardSummary(context);
      if (!mounted) return;
      setState(() {
        if (s != null) _summary = s;
        _failed = s == null && _summary == null;
      });
    });
  }

  void _openVisit(int id) {
    Navigator.of(context).pop();
    final nav = context.read<EMRNavigationController>();
    nav.passVisitId(id: id);
    nav.openVisit();
  }

  /// Opens the patient the way the Patients tab does (needs the patient's
  /// chart and episode, which the Patients list has).
  Future<void> _openPatient(SummaryAuth a) async {
    final nav = context.read<EMRNavigationController>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    var patients = EmrDataCache.peek<List<AssignedPatientData>>('pat:assigned:all');
    patients ??= await getAssignedPatients(context: context, statusFilter: 'all');
    AssignedPatientData? p;
    for (final x in patients ?? const <AssignedPatientData>[]) {
      if (x.patientId == a.patientId) p = x;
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
        body: [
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
        return _visitList(s.late, 'No late documentation.', due: true);
      case SummaryKind.pendingDocumentation:
        return _visitList(s.pending, 'No pending documentation.', due: true);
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
    if (rows.isEmpty) return const EmrEmptyState('No patients waiting for authorization.', icon: Icons.verified_outlined);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      itemCount: rows.length,
      itemBuilder: (_, i) {
        final a = rows[i];
        return _Row(
          onTap: () => _openPatient(a),
          avatarUrl: a.imgUrl,
          name: a.patientName,
          sub: a.mrn.isEmpty ? null : 'MRN ${a.mrn}',
          chip: a.status.isEmpty ? null : EmrChip(a.status, EmrC.onTheWay),
          line1: a.insurance.isEmpty ? '--' : a.insurance,
        );
      },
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
