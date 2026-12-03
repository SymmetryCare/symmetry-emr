import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_nutritional_requirements/poc_nutritional_requirements_popup.dart';

/// Plan of Care → Nutritional Requirements. Static sample rows for now.
class PocNutritionalRequirements extends StatelessWidget {
  const PocNutritionalRequirements({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Diet as Tolerated', '4/12/2025'),
    PocDateRow('High Carbohydrate', '4/12/2025'),
    PocDateRow('High Protein', '4/12/2025'),
    PocDateRow('Increase fluids to __ per day', '4/12/2025'),
    PocDateRow('Nutritional Supplement', '4/12/2025'),
    PocDateRow('Sip/Ice chips only', '4/12/2025'),
    PocDateRow('_____ Gram Sodium', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'NUTRITIONAL REQUIREMENTS',
        title: 'Nutritional Requirements',
        rows: _rows,
        popup: (_) => const PocNutritionalRequirementsPopup(),
      ),
    ]);
  }
}
