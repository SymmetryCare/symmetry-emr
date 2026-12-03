import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_prognosis/poc_prognosis_popup.dart';

/// Plan of Care → Prognosis. Static sample rows for now.
class PocPrognosis extends StatelessWidget {
  const PocPrognosis({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Good', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'PROGNOSIS',
        title: 'Prognosis',
        rows: _rows,
        popup: (_) => const PocPrognosisPopup(),
      ),
    ]);
  }
}
