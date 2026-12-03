import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_functional_limitations/poc_functional_limit_popup.dart';

/// Plan of Care → Functional Limitations. Static sample rows for now.
class PocFunctionalLimitations extends StatelessWidget {
  const PocFunctionalLimitations({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Complete Bedrest', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'FUNCTIONAL LIMITATIONS',
        title: 'Functional Limitations',
        rows: _rows,
        popup: (_) => const PocFunctionalLimitPopup(),
      ),
    ]);
  }
}
