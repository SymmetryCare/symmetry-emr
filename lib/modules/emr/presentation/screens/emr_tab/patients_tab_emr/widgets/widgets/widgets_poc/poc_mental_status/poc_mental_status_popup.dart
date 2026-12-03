import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Mental Status "+" dialog.
class PocMentalStatusPopup extends StatelessWidget {
  const PocMentalStatusPopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Mental Status',
      categories: [
        PocManageCategory(
          name: 'Mental Status',
          options: const [
            'Agitated',
            'Alert',
            'Anxious',
            'Comatose',
            'Depressed',
            'Disoriented',
            'Forgetful',
            'Having difficulty coping',
            'Inadequate support system',
            'Learning Barriers',
            'Lethargic',
            'Oriented x person, place, time, situation',
          ],
          selected: const {'Agitated', 'Alert'},
          columnBreak: 6,
        ),
      ],
    );
  }
}
