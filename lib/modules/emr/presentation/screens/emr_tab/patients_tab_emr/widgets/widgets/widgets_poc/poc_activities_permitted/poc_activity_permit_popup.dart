import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Activities Permitted "+" dialog.
class PocActivityPermitPopup extends StatelessWidget {
  const PocActivityPermitPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Activities Permitted',
      categories: [
        PocManageCategory(
          name: 'Activities Permitted',
          options: const [
            'Bedrest with Bathroom Privileges',
            'Complete Bedrest',
            'No Restrictions',
            'Perform Exercises Prescribed',
            '(Right or Left) Hip Precautions with ____ Approach',
            'Spinal Precautions',
            'Use of CAM Boot with Ambulation',
            'Use of Crutches for Ambulation',
            'Use of Hoyer Lift for Transfers',
            'Use of Human Assistance for Ambulation',
            'Use of SPC for Ambulation',
            'Use of TLSO Brace for Mobility',
            'Use of Quad Cane for Ambulation',
          ],
          selected: const {'Complete Bedrest'},
        ),
      ],
    );
  }
}
