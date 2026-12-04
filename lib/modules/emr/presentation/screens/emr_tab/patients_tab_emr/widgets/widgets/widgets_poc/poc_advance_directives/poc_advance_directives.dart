import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Advance Directives (section `advance-directives`).
class PocAdvanceDirectives extends StatelessWidget {
  const PocAdvanceDirectives({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'advance-directives',
      label: 'ADVANCE DIRECTIVES',
      title: 'Advance Directives',
      manageTitle: 'Manage Advance Directives',
    );
  }
}
