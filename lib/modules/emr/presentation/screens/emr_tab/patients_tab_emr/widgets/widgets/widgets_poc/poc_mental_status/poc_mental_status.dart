import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Mental Status (section `mental-status`).
class PocMentalStatus extends StatelessWidget {
  const PocMentalStatus({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'mental-status',
      label: 'MENTAL STATUS',
      title: 'Mental Status',
      manageTitle: 'Manage Mental Status',
    );
  }
}
