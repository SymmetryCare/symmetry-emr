import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/pending_forms_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/discharge_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/recert_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/view_start_visit.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// The visit to start for the patient whose chart is open: the visit the
/// chart was opened from, else the signed-in clinician's earliest visit with
/// this patient that is not done or missed (the Today's Visits list). Null
/// when there is none.
Future<int?> _visitToStart(BuildContext context) async {
  EMRNavigationController? nav;
  try {
    nav = context.read<EMRNavigationController>();
  } catch (_) {}
  if (nav == null) return null;
  if (nav.isViewingVisit && nav.visitId > 0) return nav.visitId;
  final patientId = nav.selectedPatient?.patientId ?? 0;
  if (patientId <= 0) return null;
  final list = await getEmrPatientVisitList(context: context, searchFilter: 'all');
  final open = list.visits
      .where((v) =>
          v.patientId == patientId && !v.isVisitCompleted && !v.isVisitMissed)
      .toList()
    ..sort((a, b) => a.visiteDateTimeFrom.compareTo(b.visiteDateTimeFrom));
  return open.isEmpty ? null : open.first.visitId;
}

/// Start Visit for the open chart's patient, the same flow as Today's
/// Visits: pending assistant forms first, recert / discharge decisions when
/// the episode calls for them, else View Start Visit.
Future<void> showStartPatientVisit(BuildContext context) async {
  final future = () async {
    final visitId = await _visitToStart(context);
    if (visitId == null || !context.mounted) return null;
    return getVisitDataUsingVisitId(context: context, visitId: visitId);
  }();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => FutureBuilder<VisitPrefillByIdModel?>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const EmrDialogLoading(
              width: 400, height: 420, kind: EmrSkeleton.lines, count: 5);
        }
        if (snapshot.hasError) {
          return const StatusPopup.error(
            "Couldn't load the visit. Please try again.",
            title: 'Visit not loaded',
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const StatusPopup.warning(
            'There is no open visit with this patient to start.',
            title: 'No visit to start',
          );
        }
        Widget startVisit() => ViewStartVisit(
              visitData: data,
              onRefresh: () {},
              allowChangeVisitType: true,
            );
        void openStartVisit() => showDialog<void>(
            context: dialogContext, builder: (_) => startVisit());
        if (data.pendingAssistantFormIds.isNotEmpty) {
          return PendingReviewFormPopup(
            visitId: data.visitId,
            patientId: data.ptId,
            visitData: data,
            allowChangeVisitType: true,
            isLastEpisode: data.isSecoundLastEpisodeVisit,
          );
        }
        if (data.episodeTriggerType == 'CALENDAR') {
          return data.remainingVisitsCount > 2
              ? RecertFormDialog(
                  visitId: data.visitId,
                  visitData: data,
                  allowChangeVisitType: true,
                )
              : DischargeVisitTypePopup(
                  visitData: data,
                  allowChangeVisitType: true,
                  onNevigate: openStartVisit,
                );
        }
        if (data.isSecoundLastEpisodeVisit ||
            data.episodeTriggerType == 'POSITION') {
          return DischargeVisitTypePopup(
            visitData: data,
            allowChangeVisitType: true,
            onNevigate: openStartVisit,
          );
        }
        return startVisit();
      },
    ),
  );
}
