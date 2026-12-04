import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Functional Limitations (section `functional-limitations`).
class PocFunctionalLimitations extends StatelessWidget {
  const PocFunctionalLimitations({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'functional-limitations',
      label: 'FUNCTIONAL LIMITATIONS',
      title: 'Functional Limitations',
      manageTitle: 'Manage Functional Limitations',
    );
  }
}
