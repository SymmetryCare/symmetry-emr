import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// Plan of Care → Frequency & Duration, one table per discipline, from
/// GET /plan-of-care/patient/{id}/frequencies. The + opens the existing
/// Frequency detail screen (still static: see that screen).
class PocFrequencies extends StatelessWidget {
  const PocFrequencies({super.key});

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<PocFrequenciesData>(
      load: (c) => getPocFrequencies(c, ptId),
      builder: (context, data, ctl) {
        final tables = <PocTableData>[
          for (final d in data.disciplines)
            PocTableData(
              '${d.discipline} Frequency',
              d.segments.isNotEmpty
                  ? [
                      for (final s in d.segments)
                        PocDateRow(frequencyWithDiscipline(d.discipline, s.text),
                            pocDate(s.startDate)),
                    ]
                  : [
                      if (d.order.isNotEmpty)
                        PocDateRow(frequencyWithDiscipline(d.discipline, d.order),
                            pocDate(d.effectiveDate)),
                    ],
            ),
        ];
        return PocSectionsPage(sections: [
          PocTableSection.multi(
            label: 'FREQUENCY & DURATION',
            tables: tables.isEmpty
                ? [const PocTableData('Frequency', [])]
                : tables,
            emptyText: 'No frequency ordered yet.',
            onAdd: () => context
                .read<EMRNavigationController>()
                .openFrequencyDetail(adding: !data.hasAny),
          ),
        ]);
      },
    );
  }
}
