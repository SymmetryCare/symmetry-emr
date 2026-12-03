import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_discharge_planning/poc_discharge_planning_popup.dart';

/// Plan of Care → Discharge Planning, one table per discipline.
/// Static sample rows for now.
class PocDischargePlanning extends StatelessWidget {
  const PocDischargePlanning({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _tables = [
    PocTableData('SN Discharge Plan', [
      PocDateRow('Discharge to care of: Self/Caregiver/Physician', '4/12/2025'),
      PocDateRow('Discharge to facility (specify): _____', '4/12/2025'),
    ]),
    PocTableData('PT Discharge Plan', [
      PocDateRow('Discharge when patient/team goals met', '4/12/2025'),
    ]),
    PocTableData('OT Discharge Plan', [
      PocDateRow("Patient's discharge goal: _____", '4/12/2025'),
    ]),
    PocTableData('ST Discharge Plan', [
      PocDateRow('DC ST', '4/12/2025'),
    ]),
    PocTableData('MSW Discharge Plan', [
      PocDateRow('Medical Social Services Evaluation Only', '4/12/2025'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection.multi(
        label: 'DISCHARGE PLANNING',
        tables: _tables,
        popup: (_) => const PocDischargePlanningPopup(),
      ),
    ]);
  }
}
