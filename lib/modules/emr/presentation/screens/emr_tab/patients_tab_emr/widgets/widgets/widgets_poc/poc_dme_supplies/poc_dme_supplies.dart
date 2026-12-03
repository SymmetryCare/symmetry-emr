import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_dme_supplies/poc_suplies_popup.dart';

/// Plan of Care → DME/Supplies: a DME table and a Supplies table.
/// Static sample rows for now.
class PocDmeSupplies extends StatelessWidget {
  const PocDmeSupplies({super.key});

  // TODO(backend): load the POC DME and supplies once an endpoint exists.
  static const _dme = [PocDateRow('Bedside Commode', '4/12/2025')];
  static const _supplies = [
    PocDateRow('Gauze', '4/12/2025'),
    PocDateRow('Wound Cleanser', '4/12/2025'),
    PocDateRow('Non-sterile Gloves', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'DME',
        title: 'DME',
        rows: _dme,
        popup: (_) => const PocDmeSupliesPopup(),
      ),
      PocTableSection(
        label: 'SUPPLIES',
        title: 'Supplies',
        rows: _supplies,
        popup: (_) => const PocDmeSupliesPopup(),
      ),
    ]);
  }
}
