import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Rehab Potential, one table per discipline (section `rehab-potential`).
class PocRehabPotential extends StatelessWidget {
  const PocRehabPotential({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'rehab-potential',
      layout: PocChecklistLayout.multi,
      label: 'REHAB POTENTIAL',
      title: 'Rehab Potential',
      manageTitle: 'Manage Rehab Potential',
    );
  }
}
