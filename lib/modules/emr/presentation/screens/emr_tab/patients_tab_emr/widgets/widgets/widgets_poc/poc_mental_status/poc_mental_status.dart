import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_mental_status/poc_mental_status_popup.dart';

/// Plan of Care → Mental Status. Static sample rows for now.
class PocMentalStatus extends StatelessWidget {
  const PocMentalStatus({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Agitated', '4/12/2025'),
    PocDateRow('Alert', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'MENTAL STATUS',
        title: 'Mental Status',
        rows: _rows,
        popup: (_) => const PocMentalStatusPopup(),
      ),
    ]);
  }
}
