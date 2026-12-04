import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Nutritional Requirements (section `nutritional-requirements`).
class PocNutritionalRequirements extends StatelessWidget {
  const PocNutritionalRequirements({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'nutritional-requirements',
      label: 'NUTRITIONAL REQUIREMENTS',
      title: 'Nutritional Requirements',
      manageTitle: 'Manage Nutritional Requirements',
      columnBreaks: {
        'diet-hydration': 10,
        'enteral-parenteral': 10,
        'pediatric-diet-hydration': 10,
      },
    );
  }
}
