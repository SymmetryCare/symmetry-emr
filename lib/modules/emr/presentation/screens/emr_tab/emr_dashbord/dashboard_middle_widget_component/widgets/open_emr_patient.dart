import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// The clinician's patients (all statuses), from the cache when the Patients
/// tab has loaded them.
Future<List<AssignedPatientData>?> loadAssignedPatientsForOpen(BuildContext context) async {
  final cached = EmrDataCache.peek<List<AssignedPatientData>>('pat:assigned:all');
  return cached ?? await getAssignedPatients(context: context, statusFilter: 'all');
}

/// Closes the dashboard popup and opens the patient the way the Patients tab
/// does (it needs the patient's chart and episode, which the Patients list
/// has). Says so when the patient is not in the clinician's list.
/// [patients]: an already loaded list, to skip the lookup.
Future<void> openEmrPatient(
  BuildContext context,
  int patientId, {
  Future<List<AssignedPatientData>?>? patients,
}) async {
  final nav = context.read<EMRNavigationController>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  var list = await (patients ?? loadAssignedPatientsForOpen(context));
  if (!context.mounted) return;
  list ??= await loadAssignedPatientsForOpen(context);
  if (!context.mounted) return;
  AssignedPatientData? p;
  for (final x in list ?? const <AssignedPatientData>[]) {
    if (x.patientId == patientId) p = x;
  }
  final ep = p?.currentEpisode;
  if (p == null || ep?.chartId == null || ep?.episodeId == null) {
    messenger?.showSnackBar(const SnackBar(content: Text('This patient is not in your Patients list.')));
    return;
  }
  Navigator.of(context).pop();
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
