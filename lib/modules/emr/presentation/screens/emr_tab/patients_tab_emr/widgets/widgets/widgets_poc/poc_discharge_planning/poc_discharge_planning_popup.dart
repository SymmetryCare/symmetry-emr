import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Discharge Planning "+" dialog, one category per discipline.
class PocDischargePlanningPopup extends StatelessWidget {
  const PocDischargePlanningPopup({super.key});

  static const _options = [
    'DC PT',
    'Discharge to care of: Self/Caregiver/Physician',
    'Discharge to facility (specify): __',
    'Discharge when medical condition stable and patient no longer in need of skilled care',
    'Discharge when patient/team goals met',
    'Evaluation Only',
  ];

  static PocManageCategory _cat(String name, Set<String> selected) =>
      PocManageCategory(
        name: name,
        options: _options,
        selected: selected,
        columnBreak: 4, // first four on the left, as in the design
      );

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load each discipline's discharge plan.
    return PocManageDialog(
      title: 'Manage Discharge Planning',
      showTickedUnderCategory: false,
      categories: [
        _cat('SN Discharge Plan', {_options[1], _options[3]}),
        _cat('PT Discharge Plan', {_options[0], _options[1], _options[2], _options[4], _options[5]}),
        _cat('OT Discharge Plan', {_options[1], _options[4], _options[5]}),
        _cat('ST Discharge Plan', {_options[4]}),
        _cat('MSW Discharge Plan', {_options[1], _options[5]}),
      ],
    );
  }
}
