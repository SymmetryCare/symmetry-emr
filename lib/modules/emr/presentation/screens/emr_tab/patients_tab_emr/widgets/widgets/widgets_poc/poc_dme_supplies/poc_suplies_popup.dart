import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → DME/Supplies "+" dialog.
class PocDmeSupliesPopup extends StatelessWidget {
  const PocDmeSupliesPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage DME/Supplies',
      categories: [
        PocManageCategory(
          name: 'DME',
          options: const [
            'Bedside Commode',
            'Hospital Bed',
            'Shower Chair',
            'Walker',
            'Wheelchair',
          ],
          selected: const {'Bedside Commode'},
        ),
        PocManageCategory(
          name: 'Supplies',
          options: const [
            'Gauze',
            'Non-sterile Gloves',
            'Wound Cleanser',
          ],
          selected: const {'Gauze', 'Non-sterile Gloves', 'Wound Cleanser'},
        ),
      ],
    );
  }
}
