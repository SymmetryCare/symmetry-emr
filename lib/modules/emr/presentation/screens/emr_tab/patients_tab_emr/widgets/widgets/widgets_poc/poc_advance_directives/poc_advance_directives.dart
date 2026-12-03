import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_advance_directives/poc_advanced_directives_popup.dart';

/// Plan of Care → Advance Directives. Static sample rows for now.
class PocAdvanceDirectives extends StatelessWidget {
  const PocAdvanceDirectives({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('DNI', '4/12/2025'),
    PocDateRow('Full Code', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'ADVANCE DIRECTIVES',
        title: 'Advance Directives',
        rows: _rows,
        popup: (_) => const PocAdvancedDirectivesPopup(),
      ),
    ]);
  }
}
