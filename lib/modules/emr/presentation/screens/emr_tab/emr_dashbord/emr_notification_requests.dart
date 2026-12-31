import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_request_components.dart';

/// A notification's Accept: the same Approve popup as the New Visit Request
/// card. [answered] runs once it was approved.
void acceptVisitRequestFromNotification(BuildContext context, RequestVisitData v, VoidCallback answered) {
  showEmrCardDialog(
    context: context,
    builder: (_) => VisitRequestApprovePopup(
      visitId: v.visitId,
      patientId: v.ptId,
      onRefresh: answered,
      patientName: v.patientName,
      mrn: v.mrn,
      patientAge: v.patientAge,
      genderName: v.genderName,
      primaryDiagnosisName: v.primaryDiagnosisName,
      patientAddress: v.patientAddress,
      visitType: v.visitType,
      requestType: v.requestType ?? 'N/A',
      visitTimeframeFrom: v.visitTimeframeFrom,
      visitTimeframeTo: v.visitTimeframeTo,
      timeFrameFrom: v.timeFrameFrom,
      timeFrameTo: v.timeFrameTo,
      canApproveDifferentDay: v.canApproveDifferentDay,
      patientImage: v.patientImage,
    ),
  );
}

/// A notification's Decline: the same Reject popup as the New Visit Request
/// card. [answered] runs once it was rejected.
void declineVisitRequestFromNotification(BuildContext context, RequestVisitData v, VoidCallback answered) {
  showEmrCardDialog(
    context: context,
    builder: (_) => VisitRequestRejectPopup(visitId: v.visitId, onRefresh: answered),
  );
}
