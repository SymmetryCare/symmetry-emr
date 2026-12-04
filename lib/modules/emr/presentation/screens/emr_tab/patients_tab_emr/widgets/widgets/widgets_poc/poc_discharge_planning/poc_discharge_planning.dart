import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Discharge Planning, one table per discipline (section `discharge-planning`).
class PocDischargePlanning extends StatelessWidget {
  const PocDischargePlanning({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'discharge-planning',
      layout: PocChecklistLayout.multi,
      label: 'DISCHARGE PLANNING',
      title: 'Discharge Planning',
      manageTitle: 'Manage Discharge Planning',
      showTickedUnderCategory: false,
      columnBreaks: {'sn': 4, 'pt': 4, 'ot': 4, 'st': 4, 'msw': 4},
    );
  }
}
