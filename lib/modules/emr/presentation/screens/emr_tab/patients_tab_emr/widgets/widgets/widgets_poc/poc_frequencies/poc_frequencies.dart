import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';

/// Plan of Care → Frequency & Duration, one table per discipline. The +
/// opens the existing Frequency detail screen. Static sample rows for now.
class PocFrequencies extends StatelessWidget {
  const PocFrequencies({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _tables = [
    PocTableData('PT Frequency', [
      PocDateRow('2 x week for 2 weeks', '4/2/2025'),
      PocDateRow('1 x week for 3 weeks', '4/07/2025'),
    ]),
    PocTableData('OT Frequency', [
      PocDateRow('1 x week for 5 weeks', '4/4/2025'),
    ]),
    PocTableData('ST Frequency', [
      PocDateRow('1 x week for 4 weeks', '4/15/2025'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection.multi(
        label: 'FREQUENCY & DURATION',
        tables: _tables,
        onAdd: () => context.read<EMRNavigationController>().openFrequencyDetail(),
      ),
    ]);
  }
}
