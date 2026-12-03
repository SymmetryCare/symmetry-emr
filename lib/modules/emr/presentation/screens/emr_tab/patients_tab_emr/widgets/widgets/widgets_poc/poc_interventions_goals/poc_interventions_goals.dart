import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';

/// Plan of Care → Interventions/Goals: SN / OT / PT interventions on the
/// left, SN / OT / PT goals on the right (one column under 800 px).
/// Static sample rows for now.
class PocInterventionsGoals extends StatelessWidget {
  const PocInterventionsGoals({super.key});

  // TODO(backend): load interventions and goals per discipline once an
  // endpoint exists. TODO(design): no add popup exists yet for the "+".
  static const _sample = [
    PocDateRow(
      'Lorem Ipsum is simply dummy text of the printing and typesetting industry.',
      '4/12/2025',
    ),
  ];

  static const _disciplines = ['SN', 'OT', 'PT'];

  static Widget _column(String kind) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < _disciplines.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSize.s20),
            PocTableSection(
              label: '${_disciplines[i]} ${kind.toUpperCase()}',
              title: '${_disciplines[i]} $kind',
              rows: _sample,
              maxWidth: double.infinity,
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 800) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _column('Interventions'),
              const SizedBox(height: AppSize.s20),
              _column('Goals'),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _column('Interventions')),
            const SizedBox(width: AppSize.s40),
            Expanded(child: _column('Goals')),
          ],
        );
      }),
    );
  }
}
