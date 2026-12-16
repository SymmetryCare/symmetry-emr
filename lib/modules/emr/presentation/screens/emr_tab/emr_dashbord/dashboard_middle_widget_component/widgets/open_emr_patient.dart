import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// The clinician's patients (all statuses), from the cache when the Patients
/// tab has loaded them.
Future<List<AssignedPatientData>?> loadAssignedPatientsForOpen(BuildContext context) async {
  final cached = EmrDataCache.peek<List<AssignedPatientData>>('pat:assigned:all');
  return cached ?? await getAssignedPatients(context: context, statusFilter: 'all');
}

/// Closes the dashboard popup and opens the patient the way the Patients tab
/// does (it needs the patient's chart and episode, which the Patients list
/// has). Returns false when the patient is not in the clinician's list, and
/// says so in a snack bar unless [notifyNotFound] is false.
/// [patients]: an already loaded list, to skip the lookup.
/// [closeRoutes]: how many popups to close (2 for a popup over a popup).
Future<bool> openEmrPatient(
  BuildContext context,
  int patientId, {
  Future<List<AssignedPatientData>?>? patients,
  int closeRoutes = 1,
  bool notifyNotFound = true,
}) async {
  final nav = context.read<EMRNavigationController>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  var list = await (patients ?? loadAssignedPatientsForOpen(context));
  if (!context.mounted) return false;
  list ??= await loadAssignedPatientsForOpen(context);
  if (!context.mounted) return false;
  AssignedPatientData? p;
  for (final x in list ?? const <AssignedPatientData>[]) {
    if (x.patientId == patientId) p = x;
  }
  final ep = p?.currentEpisode;
  if (p == null || ep?.chartId == null || ep?.episodeId == null) {
    if (notifyNotFound) {
      messenger?.showSnackBar(const SnackBar(content: Text('This patient is not in your Patients list.')));
    }
    return false;
  }
  final navigator = Navigator.of(context);
  for (var i = 0; i < closeRoutes && navigator.canPop(); i++) {
    navigator.pop();
  }
  const pairs = [
    [Color(0xFFF3E5F5), Color(0xFF6A1B9A)],
    [Color(0xFFE3F2FD), Color(0xFF1565C0)],
    [Color(0xFFE8F5E9), Color(0xFF2E7D32)],
    [Color(0xFFFFF3E0), Color(0xFFE65100)],
    [Color(0xFFFCE4EC), Color(0xFFC62828)],
  ];
  final pair = pairs[(p.patientId ?? 0) % pairs.length];
  final physician = p.physician;
  nav.openPatientDetail(EMRSelectedPatient(
    patientId: p.patientId ?? 0,
    name: p.patientName ?? '',
    initials: EmrAvatar.initialsOf(p.patientName ?? ''),
    avatarBgValue: pair[0].toARGB32(),
    avatarTextValue: pair[1].toARGB32(),
    mrn: orEmpty(p.mrn?.toString()),
    episode: 'Ch ${ep!.chartId} Ep ${ep.episodeId}',
    physician: (physician?.name?.isNotEmpty == true && physician?.contact?.isNotEmpty == true)
        ? '${physician!.name} | ${physician.contact}'
        : kEmptyValue,
    diagnosis: p.primaryDiagnosis ?? '',
    insurance: p.insurance ?? '',
    authorization: (p.authStatus?.isAuthorized ?? false) ? 'A' : 'N',
    status: p.patientStatus ?? '',
    chartId: ep.chartId!,
    episodeId: ep.episodeId!,
  ));
  return true;
}

/// A patient's photo or name. Tapping it opens the patient's chart, the same
/// everywhere in the EMR; the rest of the row keeps its own tap (Visit
/// Details). [closeRoutes]: the popups to close first (0 on a page).
class EmrPatientTap extends StatelessWidget {
  const EmrPatientTap({
    super.key,
    required this.patientId,
    required this.child,
    this.closeRoutes = 1,
    this.patients,
  });

  final int patientId;
  final Widget child;
  final int closeRoutes;
  final Future<List<AssignedPatientData>?>? patients;

  @override
  Widget build(BuildContext context) {
    if (patientId <= 0) return child;
    return Tooltip(
      message: "Open the patient's chart",
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openEmrPatient(context, patientId,
              closeRoutes: closeRoutes, patients: patients),
          child: child,
        ),
      ),
    );
  }
}
