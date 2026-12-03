import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Functional Limitations "+" dialog.
class PocFunctionalLimitPopup extends StatelessWidget {
  const PocFunctionalLimitPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Functional Limitations',
      categories: [
        PocManageCategory(
          name: 'Functional Limitations',
          options: const [
            'Ambulation',
            'Amputation',
            'Bladder Incontinence',
            'Bowel Incontinence',
            'Contracture',
            'Dyspnea With Min. Exertion',
            'Endurance',
            'Hearing',
            'Legally Blind',
            'Paralysis',
            'Speech',
          ],
          selected: const {'Ambulation', 'Amputation', 'Bowel Incontinence', 'Dyspnea With Min. Exertion'},
          columnBreak: 6,
        ),
      ],
    );
  }
}
