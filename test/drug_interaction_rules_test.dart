import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_rules.dart';

void main() {
  final duplicate = PocInteraction.fromJson({
    'type': 'duplicate_therapy',
    'title': 'Duplicate Therapy',
    'drugA': 'Lisinopril 10 mg',
    'drugB': 'Enalapril 5 mg',
    'label': 'Same drug class: ACE Inhibitor',
    'detail': 'Both medications belong to the same drug class.',
  });
  final allergy = PocInteraction.fromJson({
    'type': 'allergy',
    'title': 'Allergy',
    'drugA': 'Amoxicillin 500 mg',
    'drugB': null,
    'label': 'Allergy: Penicillin',
    'detail': 'The patient has a recorded allergy to Penicillin.',
  });

  test('cards name the finding and the medications', () {
    expect(interactionHeading(duplicate), 'Duplicate Therapy:');
    expect(interactionDrugs(duplicate), 'Lisinopril 10 mg with Enalapril 5 mg');
    expect(interactionHeading(allergy), 'Allergy:');
    expect(interactionDrugs(allergy), 'Amoxicillin 500 mg');
  });

  test('Copy Interactions copies what was found, or that nothing was', () {
    expect(interactionsText([]), kNoInteractions);
    expect(
      interactionsText([duplicate, allergy]),
      'Duplicate Therapy:\nLisinopril 10 mg with Enalapril 5 mg\nSame drug class: ACE Inhibitor - Both medications belong to the same drug class.\n\n'
      'Allergy:\nAmoxicillin 500 mg\nAllergy: Penicillin - The patient has a recorded allergy to Penicillin.',
    );
  });

  test('a discontinued medication keeps its date and reason', () {
    final m = PocMedicationData.fromJson({'id': 3, 'name': 'Aspirin', 'status': 'discontinued', 'discontinuedDate': '2026-12-18', 'reason': 'Bleeding risk'});
    expect(m.discontinuedDate, '2026-12-18');
    expect(m.discontinuedReason, 'Bleeding risk');
  });
}
