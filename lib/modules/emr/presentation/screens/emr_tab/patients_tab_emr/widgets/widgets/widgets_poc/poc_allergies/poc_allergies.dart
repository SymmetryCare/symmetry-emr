import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_allergies/poc_allergies_popup.dart';

/// Plan of Care → Allergies. Static sample rows for now.
class PocAllergies extends StatelessWidget {
  const PocAllergies({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Penicillin-rash', '4/12/2025'),
    PocDateRow('No known food or latex allergies', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'ALLERGIES & ADVERSE REACTIONS',
        title: 'Allergies',
        rows: _rows,
        popup: (_) => const PocAllergiesPopup(),
      ),
    ]);
  }
}
