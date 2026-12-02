import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary.dart';

/// Completed visits past their documentation deadline, from the dashboard summary.
class LateDocumentationPopup extends StatelessWidget {
  const LateDocumentationPopup({super.key});

  @override
  Widget build(BuildContext context) => const SummaryPopup(kind: SummaryKind.lateDocumentation);
}
