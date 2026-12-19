import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/resources/establishment_resources/establish_theme_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/tab_screen/emr_insurance_tab/emr_insurance_info.dart';

/// Patient Profile → Insurance: Primary / Secondary, read-only.
class EmrIsuerenceTab extends StatefulWidget {
  final int patientId;
  const EmrIsuerenceTab({super.key, required this.patientId});

  @override
  State<EmrIsuerenceTab> createState() => _EmrIsuerenceTabState();
}

class _EmrIsuerenceTabState extends State<EmrIsuerenceTab> {
  int selectedIndex = 0;

  Widget _pill(int index, String text, double width) {
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: () => setState(() => selectedIndex = index),
      child: Container(
        height: AppSize.s30,
        width: width,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          color: selectedIndex == index ? Colors.white : Colors.transparent,
        ),
        child: Center(child: Text(text, style: BlueBgTabbar.customTextStyle(index, selectedIndex))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSize.s12),
        Container(
          height: AppSize.s30,
          width: AppSize.s315,
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                offset: const Offset(0, 4),
                blurRadius: 4,
              ),
            ],
            borderRadius: BorderRadius.circular(20),
            color: ColorManager.blueprime,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _pill(0, 'Primary', AppSize.s160),
              _pill(1, 'Secondary', AppSize.s155),
            ],
          ),
        ),
        const SizedBox(height: AppSize.s10),
        Offstage(
          offstage: selectedIndex != 0,
          child: EmrInsuranceInfo(patientId: widget.patientId, primary: true),
        ),
        Offstage(
          offstage: selectedIndex != 1,
          child: EmrInsuranceInfo(patientId: widget.patientId, primary: false),
        ),
      ],
    );
  }
}
