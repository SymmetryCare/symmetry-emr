import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_rehab_potential/poc_rehab_potential_popup.dart';

/// Plan of Care → Rehab Potential, one table per discipline.
/// Static sample rows for now.
class PocRehabPotential extends StatelessWidget {
  const PocRehabPotential({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _tables = [
    PocTableData('SN Rehab Potential', [PocDateRow('Good', '4/12/2025')]),
    PocTableData('OT Rehab Potential', [PocDateRow('Fair', '4/12/2025')]),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection.multi(
        label: 'REHAB POTENTIAL',
        tables: _tables,
        popup: (_) => const PocRehabPotentialPopup(),
      ),
    ]);
  }
}
