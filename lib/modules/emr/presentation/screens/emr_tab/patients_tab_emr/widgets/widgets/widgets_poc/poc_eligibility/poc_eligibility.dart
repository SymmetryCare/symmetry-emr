import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_eligibility/poc_eligibility_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';

/// The eligibility data together with the option labels (criterion keys to text).
class _EligibilityBundle {
  final PocEligibilityData data;
  final PocEligibilityOptions options;
  const _EligibilityBundle(this.data, this.options);
}

/// Plan of Care → Eligibility: Homebound Status (with Level 1 / Level 2
/// criteria) and Face to Face Encounter.
/// GET /plan-of-care/patient/{id}/eligibility + /plan-of-care/options/eligibility;
/// the "+" dialog saves with PATCH on the first path.
class PocEligibility extends StatelessWidget {
  const PocEligibility({super.key});

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<_EligibilityBundle>(
      load: (c) async {
        final results = await Future.wait([
          getPocEligibility(c, ptId),
          getPocEligibilityOptions(c),
        ]);
        return _EligibilityBundle(
            results[0] as PocEligibilityData, results[1] as PocEligibilityOptions);
      },
      builder: (context, b, ctl) => _content(context, ptId, b, ctl),
    );
  }

  Widget _content(BuildContext context, int ptId, _EligibilityBundle b,
      PocLoaderController<_EligibilityBundle> ctl) {
    final d = b.data;
    final o = b.options;

    final level1 = <String>[
      for (final k in d.criteria)
        if (k == 'illness_devices' && d.devices.isNotEmpty)
          '${o.level1Label(k)} ${d.devices.map(o.deviceLabel).join(', ')}'
        else if (k == 'other' && d.otherText.isNotEmpty)
          d.otherText
        else
          o.level1Label(k),
    ];
    final level2 = <String>[
      if (d.hasHomebound)
        'A normal inability to leave the home exists and leaving home requires a considerable and taxing effort: '
            '${d.normalInability ? 'Yes' : 'No'}',
      if (d.conditionNarrative.isNotEmpty) d.conditionNarrative,
    ];

    final f2fText = d.f2fNotRequired
        ? 'Face-to-face encounter not required.'
        : d.f2fText;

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
            onAdd: () async {
              final saved = await showDialog<PocEligibilityData>(
                context: context,
                builder: (_) =>
                    PocEligibilityPopup(ptId: ptId, initial: d, options: o),
              );
              if (saved == null) return;
              ctl.set(_EligibilityBundle(saved, o));
              if (context.mounted) PocOrderScope.read(context)?.saved('eligibility');
            },
          ),
          const SizedBox(height: AppSize.s12),
          PocDateTable(
            title: 'Homebound Status',
            emptyText: 'No homebound status documented yet.',
            rows: [
              if (d.narrative.isNotEmpty)
                PocDateRow(d.narrative, pocDate(d.homeboundStart),
                    below: const PocOrderLine(
                        section: 'eligibility', itemKey: kPocHomeboundKey)),
            ],
            footer: [
              if (level1.isNotEmpty)
                PocCollapsibleRow(
                  title: 'Level 1 Criteria (Assistance/Condition)',
                  showDivider: level2.isNotEmpty,
                  children: [for (final t in level1) PocBullet(t)],
                ),
              if (level2.isNotEmpty)
                PocCollapsibleRow(
                  title: 'Level 2 Criteria (Inability/Taxing Effort)',
                  showDivider: false,
                  children: [for (final t in level2) PocBullet(t)],
                ),
            ],
          ),
          const SizedBox(height: AppSize.s12),
          PocDateTable(
            title: 'Face to Face Encounter',
            emptyText: 'No face-to-face encounter documented yet.',
            rows: [
              if (f2fText.isNotEmpty)
                PocDateRow(f2fText, pocDate(d.f2fStart),
                    below: const PocOrderLine(
                        section: 'eligibility', itemKey: kPocFaceToFaceKey)),
            ],
          ),
        ],
      ),
    );
  }
}
