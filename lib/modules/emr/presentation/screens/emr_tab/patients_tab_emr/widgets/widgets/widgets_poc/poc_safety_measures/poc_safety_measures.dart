import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Safety Measures (section `safety-measures`).
class PocSafetyMeasures extends StatelessWidget {
  const PocSafetyMeasures({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'safety-measures',
      label: 'SAFETY MEASURES',
      title: 'Safety Measures',
      manageTitle: 'Manage Safety Measures',
    );
  }
}
