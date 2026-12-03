import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Advance Directives "+" dialog.
class PocAdvancedDirectivesPopup extends StatelessWidget {
  const PocAdvancedDirectivesPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the directive list and the patient's selection.
    return PocManageDialog(
      title: 'Manage Advance Directives',
      customLabel: 'Custom',
      customHint: 'Enter Here To Add New Customised Text',
      categories: [
        PocManageCategory(
          name: 'Advance Directives',
          options: const ['DNI', 'DNR', 'Full Code'],
          selected: const {'Full Code'},
          columnBreak: 2, // DNI, DNR | Full Code
        ),
      ],
    );
  }
}
