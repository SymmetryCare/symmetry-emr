import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary.dart';

/// Open Recert / Reassessment / Supervisory / ROC visits in the next 14 days, from the dashboard summary.
class RecertReassessmentPopup extends StatelessWidget {
  const RecertReassessmentPopup({super.key});

  @override
  Widget build(BuildContext context) => const SummaryPopup(kind: SummaryKind.recerts);
}
