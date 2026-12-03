import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';

/// Plan of Care → Rehab Potential "+" dialog, one category per discipline.
class PocRehabPotentialPopup extends StatelessWidget {
  const PocRehabPotentialPopup({super.key});

  static const _options = ['Excellent', 'Fair', 'Good', 'Guarded', 'Poor'];

  @override
  Widget build(BuildContext context) {
    // TODO(backend): load each discipline's rehab potential.
    return PocManageDialog(
      title: 'Manage Rehab Potential',
      categories: [
        PocManageCategory(
            name: 'SN Rehab Potential', options: _options, selected: const {'Excellent', 'Poor'}),
        PocManageCategory(
            name: 'PT Rehab Potential', options: _options, selected: const {'Excellent', 'Fair', 'Good', 'Guarded', 'Poor'}),
        PocManageCategory(
            name: 'OT Rehab Potential', options: _options, selected: const {'Fair'}),
        PocManageCategory(
            name: 'ST Rehab Potential', options: _options, selected: const {'Excellent', 'Fair', 'Good'}),
      ],
    );
  }
}
