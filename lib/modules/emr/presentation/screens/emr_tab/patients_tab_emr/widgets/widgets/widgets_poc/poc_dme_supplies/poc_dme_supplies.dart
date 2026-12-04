import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → DME/Supplies: a DME table and a Supplies table (section `dme-supplies`).
class PocDmeSupplies extends StatelessWidget {
  const PocDmeSupplies({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'dme-supplies',
      layout: PocChecklistLayout.sections,
      label: 'DME',
      title: 'DME',
      manageTitle: 'Manage DME/Supplies',
      categoryLabels: {
        'dme': ('DME', 'DME'),
        'supplies': ('SUPPLIES', 'Supplies'),
      },
    );
  }
}
