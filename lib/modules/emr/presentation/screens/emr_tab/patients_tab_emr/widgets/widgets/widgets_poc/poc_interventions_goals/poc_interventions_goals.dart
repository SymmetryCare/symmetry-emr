import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';

/// Plan of Care → Interventions/Goals: interventions on the left, goals on
/// the right (one column under 800 px), one table per discipline that has
/// entries. From GET /plan-of-care/patient/{id}/interventions-goals.
/// TODO(design): no add popup exists yet for the "+" (the backend can save
/// with PATCH on the same path).
class PocInterventionsGoals extends StatelessWidget {
  const PocInterventionsGoals({super.key});

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<PocInterventionsGoalsData>(
      load: (c) => getPocInterventionsGoals(c, ptId),
      builder: (context, data, ctl) => _content(context, data),
    );
  }

  Widget _content(BuildContext context, PocInterventionsGoalsData data) {
    final hasAny = data.disciplines
        .any((d) => d.interventions.isNotEmpty || d.goals.isNotEmpty);
    if (!hasAny) {
      return PocSectionsPage(sections: [
        PocTableSection(
          label: 'INTERVENTIONS/GOALS',
          title: 'Interventions/Goals',
          rows: const [],
          maxWidth: double.infinity,
          emptyText: 'No interventions or goals recorded yet.',
        ),
      ]);
    }

    Widget column(String kind, bool goals) {
      final tables = [
        for (final d in data.disciplines)
          if ((goals ? d.goals : d.interventions).isNotEmpty) d,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < tables.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSize.s20),
            PocTableSection(
              label: '${tables[i].discipline} ${kind.toUpperCase()}',
              title: '${tables[i].discipline} $kind',
              rows: [
                for (final e in (goals ? tables[i].goals : tables[i].interventions))
                  PocDateRow(_text(e, goals), pocDate(e.startDate),
                      data: e,
                      below: PocOrderLine(
                          section: 'interventions-goals', itemKey: '${e.itemId}')),
              ],
              onInfo: (row) => _info(context, row, kind),
              maxWidth: double.infinity,
            ),
          ],
          if (tables.isEmpty)
            PocTableSection(
              label: kind.toUpperCase(),
              title: kind,
              rows: const [],
              maxWidth: double.infinity,
              emptyText: 'No ${kind.toLowerCase()} recorded yet.',
            ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 800) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              column('Interventions', false),
              const SizedBox(height: AppSize.s20),
              column('Goals', true),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: column('Interventions', false)),
            const SizedBox(width: AppSize.s40),
            Expanded(child: column('Goals', true)),
          ],
        );
      }),
    );
  }

  static String _text(PocIgEntry e, bool goal) {
    final by = goal && e.achieveBy.isNotEmpty ? ' (Achieve by ${pocDate(e.achieveBy)})' : '';
    return '${e.text}$by';
  }

  void _info(BuildContext context, PocDateRow row, String kind) {
    final e = row.data;
    if (e is! PocIgEntry) return;
    showPocItemDetails(
      context,
      rows: [
        MapEntry(kind == 'Goals' ? 'Goal' : 'Intervention', e.text),
        if (e.bodySystem.isNotEmpty) MapEntry('Body system', e.bodySystem),
        if (e.achieveBy.isNotEmpty) MapEntry('Achieve by', pocDate(e.achieveBy)),
        MapEntry('Effective', pocDate(e.startDate)),
        if (e.source.formName.isNotEmpty) MapEntry('Form', e.source.formName),
        if (e.source.clinicianName.isNotEmpty) MapEntry('Clinician', e.source.clinicianName),
      ],
      history: () => getPocItemHistory(context, e.itemId),
    );
  }
}
