import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_activities_permitted/poc_activity_permit_popup.dart';

/// Plan of Care → Activities Permitted. Static sample rows for now.
class PocActivitiesPermitted extends StatelessWidget {
  const PocActivitiesPermitted({super.key});

  // TODO(backend): load from the POC API once an endpoint exists.
  static const _rows = [
    PocDateRow('Complete Bedrest', '4/12/2025'),
  ];

  @override
  Widget build(BuildContext context) {
    return PocSectionsPage(sections: [
      PocTableSection(
        label: 'ACTIVITIES PERMITTED',
        title: 'Activities Permitted',
        rows: _rows,
        popup: (_) => const PocActivityPermitPopup(),
      ),
    ]);
  }
}
