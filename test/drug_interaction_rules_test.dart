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

  PocInteraction drugDrug(String severity, [String a = 'Drug A']) => PocInteraction.fromJson({
        'type': 'drug_drug',
        'severity': severity,
        'drugA': a,
        'drugB': 'Drug B',
        'label': 'Bleeding risk',
        'mechanism': 'Both slow clotting.',
        'effects': 'Bleeding.',
        'management': 'Watch for bruising.',
      });

  test('the medications of a finding', () {
    expect(interactionDrugs(duplicate), 'Lisinopril 10 mg with Enalapril 5 mg');
    expect(interactionDrugs(allergy), 'Amoxicillin 500 mg');
  });

  test('groups go from the most serious to the least; nothing is lost', () {
    final all = [
      drugDrug('minor'), drugDrug('moderate'), drugDrug('unheard of'), drugDrug(''),
      duplicate, allergy, drugDrug('major'), drugDrug('Severe'), drugDrug('contraindicated'),
    ];
    final groups = groupInteractions(all);
    expect(groups.keys, InteractionGroup.values);
    expect(groups.values.expand((l) => l).toSet(), all.toSet());
    expect(groups[InteractionGroup.severe], hasLength(2));
    expect(groups[InteractionGroup.other], hasLength(2));
  });

  test("today's plain list: the scope note says it is not a drug-drug check", () {
    final none = PocInteractionCheck.fromJson([]);
    expect(none.status, InteractionCheckStatus.complete);
    expect(noInteractionsText(none), kNoInteractions);
    expect(interactionNote(none), kInteractionScope);
    expect(interactionsText(none), '$kNoInteractions\n\n$kInteractionScope');
  });

  test('an unfinished check never reads as "no interactions"', () {
    for (final j in [
      {'status': 'incomplete', 'interactions': []},
      {'status': 'unavailable', 'interactions': []},
      {'status': 'something new', 'interactions': []},
      {'interactions': []},
      {'status': 'complete'},
      {'status': 'complete', 'interactions': [], 'notChecked': ['Fish oil']},
    ]) {
      final c = PocInteractionCheck.fromJson(j);
      expect(c.status, isNot(InteractionCheckStatus.complete), reason: '$j');
      expect(interactionWarning(c), isNotEmpty, reason: '$j');
      expect(interactionsText(c), isNot(contains('No interactions found')), reason: '$j');
    }
    for (final broken in [null, 'text', {'status': 'complete', 'interactions': 'x'}, ['x']]) {
      expect(() => PocInteractionCheck.fromJson(broken), throwsFormatException);
    }
    final c = PocInteractionCheck.fromJson({
      'status': 'incomplete', 'interactions': [], 'notChecked': [{'name': 'Fish oil', 'reason': 'no match'}],
    });
    expect(interactionWarning(c), 'This check is not complete. Not checked: Fish oil.');
  });

  test('a check that did not run shows no source or time', () {
    final c = PocInteractionCheck.fromJson({
      'status': 'unavailable', 'checkedAt': '2026-12-29T14:05:00.000Z', 'source': {'name': 'Drug database'},
    });
    expect(interactionNote(c), kInteractionCaution);
  });

  test('Copy Interactions has the full text, opened or not', () {
    final c = PocInteractionCheck.fromJson({
      'status': 'complete',
      'checkedAt': '2026-12-29T14:05:00.000Z',
      'source': {'name': 'Drug database'},
      'interactions': [
        {'type': 'drug_drug', 'severity': 'moderate', 'drugA': 'A', 'drugB': 'B', 'label': 'Bleeding risk',
         'mechanism': 'Why.', 'effects': 'Risk.', 'management': 'Do.'},
        {'type': 'allergy', 'severity': 'severe', 'drugA': 'C', 'detail': 'Allergic.'},
      ],
    });
    expect(
      interactionsText(c),
      'Allergy: C\nSeverity: Severe\nAllergic.\n\n'
      'Moderate: A with B\nBleeding risk\nHow and why they interact: Why.\nRisks: Risk.\nHow to manage: Do.\n\n'
      'Source: Drug database. Checked 12/29/2026 2:05 PM. $kInteractionCaution',
    );
  });

  test('a discontinued medication keeps its date and reason', () {
    final m = PocMedicationData.fromJson({'id': 3, 'name': 'Aspirin', 'status': 'discontinued', 'discontinuedDate': '2026-12-18', 'reason': 'Bleeding risk'});
    expect(m.discontinuedDate, '2026-12-18');
    expect(m.discontinuedReason, 'Bleeding risk');
  });
}
