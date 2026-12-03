import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Safety Measures "+" dialog.
class PocSafetyMeasurePopup extends StatelessWidget {
  const PocSafetyMeasurePopup({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load the options and the patient's selection.
    return PocManageDialog(
      title: 'Manage Safety Measures',
      categories: [
        PocManageCategory(
          name: 'Safety Measures',
          options: const [
            '24 hr. supervision',
            '911 Protocol',
            'Anticoagulant Precautions',
            'Aspiration Precautions',
            'Clear Pathways',
            'Diabetic precautions',
            'Elevate Head of Bed',
            'Emergency Plan Developed',
            'Equipment Safety',
            'Fall Precautions',
            'Hazardous Waste Disposal',
            'Keep Pathways Clear',
            'Keep Siderails Up',
            'Medication Safety/Storage',
            'O2 Precautions',
            'Safety in ADLs',
            'Seizure Precautions',
            'Slow Position Change',
            'Standard Precautions/Infection Control',
          ],
          selected: const {'24 hr. supervision', 'Anticoagulant Precautions', 'Aspiration Precautions', 'Elevate Head of Bed', 'Keep Pathways Clear'},
        ),
      ],
    );
  }
}
