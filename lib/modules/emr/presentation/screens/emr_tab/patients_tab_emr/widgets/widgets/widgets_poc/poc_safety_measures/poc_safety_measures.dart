import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_safety_measures/poc_safety_measure_popup.dart';

/// Plan of Care → Safety Measures. Static sample rows for now.
class PocSafetyMeasures extends StatelessWidget {
  const PocSafetyMeasures({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('24 hr. supervision', '4/12/2025'),
    PocDateRow('Anticoagulant Precautions', '4/12/2025'),
    PocDateRow('Aspiration Precautions', '4/12/2025'),
    PocDateRow('Elevate Head of Bed', '4/12/2025'),
    PocDateRow('Keep Pathways Clear', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'SAFETY MEASURES',
        title: 'Safety Measures',
        rows: _rows,
        popup: (_) => const PocSafetyMeasurePopup(),
      ),
    ]);
  }
}
