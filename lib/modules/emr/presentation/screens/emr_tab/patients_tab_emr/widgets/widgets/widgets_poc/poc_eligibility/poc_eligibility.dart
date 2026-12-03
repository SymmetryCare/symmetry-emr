import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_eligibility/poc_eligibility_popup.dart';

/// Plan of Care → Eligibility: Homebound Status (with Level 1 / Level 2
/// criteria) and Face to Face Encounter. Static sample data for now.
class PocEligibility extends StatelessWidget {
  const PocEligibility({super.key});

  // TODO(backend): load the POC eligibility once an endpoint exists.
  static const _homebound = PocDateRow(
    'This patient is currently homebound due to weakness as determined by skilled assessment. '
        'The patient needs standby assistance of another person to leave their place of residence '
        'and requires the use of FWW for safety with mobility. The patient is a fall risk as '
        'determined by scoring a 4 on the MAHC-10 standardized assessment. Additionally, the patient '
        'has severe cognitive deficits 2/2 Alzheimer\'s Disease causing the patient to be homebound at this time.',
    '4/12/2025',
  );

  static const _faceToFace = PocDateRow(
    'I certify/recertify that the above-stated patient is homebound and that upon completion of the '
        'FTF encounter, has a need/continued need for intermittent skilled nursing, physical therapy, '
        'and/or speech or occupational therapy services in their home for their current diagnosis as '
        'outlined in their initial plan of care. This patient is under my care, and I will periodically '
        'review and update the plan of care as required. I further certify that this patient had a '
        'face-to-face on 04/10/2025 that was related to the primary reason the patient requires home '
        'health services.',
    '4/12/2025',
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeaderPOC(
            label: 'ELIGIBILITY',
            labelColor: ColorManager.red,
            compact: true,
            onAdd: () => showDialog(
              context: context,
              builder: (_) => const PocEligibilityPopup(),
            ),
          ),
          const SizedBox(height: AppSize.s12),
          const PocDateTable(
            title: 'Homebound Status',
            rows: [_homebound],
            footer: [
              PocCollapsibleRow(
                title: 'Level 1 Criteria (Assistance/Condition)',
                children: [
                  PocBullet('Assistance of another person in order to leave place of residence'),
                  PocBullet('Because of illness or injury, the patient needs aid of supportive devices: Walker'),
                ],
              ),
              PocCollapsibleRow(
                title: 'Level 2 Criteria (Inability/Taxing Effort)',
                showDivider: false,
                children: [
                  PocBullet('A normal inability to leave the home exists and leaving home requires a considerable and taxing effort: Yes'),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSize.s12),
          const PocDateTable(
            title: 'Face to Face Encounter',
            rows: [_faceToFace],
          ),
        ],
      ),
    );
  }
}
