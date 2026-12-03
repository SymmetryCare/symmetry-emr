import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Prognosis "+" dialog.
class PocPrognosisPopup extends StatelessWidget {
  const PocPrognosisPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Prognosis',
      categories: [
        PocManageCategory(
          name: 'Prognosis',
          options: const [
            'Excellent',
            'Fair',
            'Good',
            'Guarded',
            'Poor',
          ],
          selected: const {'Good'},
        ),
      ],
    );
  }
}
