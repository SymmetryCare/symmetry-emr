import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_checklist.dart';

/// Plan of Care → Activities Permitted (section `activities-permitted`).
class PocActivitiesPermitted extends StatelessWidget {
  const PocActivitiesPermitted({super.key});

  @override
  Widget build(BuildContext context) {
    return const PocChecklist(
      sectionKey: 'activities-permitted',
      label: 'ACTIVITIES PERMITTED',
      title: 'Activities Permitted',
      manageTitle: 'Manage Activities Permitted',
    );
  }
}
