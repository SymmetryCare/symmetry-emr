import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary.dart';

/// Patients with visits coming up whose primary insurance is not authorized, from the dashboard summary.
class AuthorizationStatusPopup extends StatelessWidget {
  const AuthorizationStatusPopup({super.key});

  @override
  Widget build(BuildContext context) => const SummaryPopup(kind: SummaryKind.authorization);
}
