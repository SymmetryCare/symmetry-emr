import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/open_visit_form.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_allergies/poc_allergies_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';

/// Plan of Care → Allergies, from GET /patient-allergies?patientId=.
/// The "+" opens the Edit Allergies dialog; the list reloads when it closes.
class PocAllergies extends StatelessWidget {
  const PocAllergies({super.key});

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<List<PocAllergyData>>(
      load: (c) => getPocAllergies(c, ptId),
      builder: (context, allergies, ctl) {
        return PocSectionsPage(sections: [
          PocTableSection(
            label: 'ALLERGIES & ADVERSE REACTIONS',
            title: 'Allergies',
            emptyText: 'No allergies recorded.',
            rows: [
              for (final a in allergies)
                PocDateRow(a.text, pocDate(a.startDate), data: a),
            ],
            onInfo: (row) {
              final a = row.data;
              if (a is! PocAllergyData) return;
              showPocItemDetails(context, rows: [
                MapEntry('Allergy', a.allergen),
                MapEntry('Reaction', a.reaction),
                MapEntry('Start', pocDate(a.startDate)),
                if (a.source.formName.isNotEmpty) MapEntry('Form', a.source.formName),
                if (a.source.clinicianName.isNotEmpty)
                  MapEntry('Clinician', a.source.clinicianName),
              ]);
            },
            onAdd: () async {
              await showDialog(
                context: context,
                builder: (_) => PocAllergiesPopup(
                  ptId: ptId,
                  // Create Order opens the Physician Order it started (6.1).
                  openOrderForm: (c, id) => openVisitForm(c, patientFormId: id, patientId: ptId),
                ),
              );
              ctl.reload();
            },
          ),
        ]);
      },
    );
  }
}
