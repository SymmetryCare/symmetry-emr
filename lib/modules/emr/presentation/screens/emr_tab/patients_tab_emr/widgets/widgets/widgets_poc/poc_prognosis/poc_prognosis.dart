import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Prognosis (section `prognosis`).
class PocPrognosis extends StatelessWidget {
  const PocPrognosis({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'prognosis',
      label: 'PROGNOSIS',
      title: 'Prognosis',
      manageTitle: 'Manage Prognosis',
    );
  }
}
