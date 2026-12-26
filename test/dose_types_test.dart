import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

final tablet = doseTypeOf('tablet')!;
final ml = doseTypeOf('ml')!;
final unit = doseTypeOf('unit')!;

MedicationForm form(String dose, {DoseType? type, List<DoseType> types = const []}) => MedicationForm(
    name: 'A', startDate: '12/01/2026', endDate: '', dose: dose, doseType: type, doseTypes: types,
    frequency: 'Daily', indication: 'x');

void main() {
  test('an amount is a number, a fraction or a range, cleaned', () {
    expect(doseAmountOf('1'), '1');
    expect(doseAmountOf(' .5 '), '0.5');
    expect(doseAmountOf('5.0'), '5');
    expect(doseAmountOf('2.50'), '2.5');
    expect(doseAmountOf('5,000'), '5000');
    expect(doseAmountOf('10'), '10');
    expect(doseAmountOf('100'), '100');
    expect(doseAmountOf('1/2'), '1/2');
    expect(doseAmountOf('1 1/2'), '1 1/2');
    expect(doseAmountOf('1 - 2'), '1-2');
    for (final bad in ['', 'one', '1 tab', '-1', '1-', 'per sliding scale']) {
      expect(doseAmountOf(bad), isNull, reason: bad);
    }
    expect(doseAmountIsPositive('0'), isFalse);
    expect(doseAmountIsPositive('0-1'), isFalse);
    expect(doseAmountIsPositive('1/2'), isTrue);
  });

  test('the text is singular up to 1, plural above; units do not change', () {
    expect(doseText('1', tablet), '1 tablet');
    expect(doseText('0.5', tablet), '0.5 tablet');
    expect(doseText('1/2', tablet), '1/2 tablet');
    expect(doseText('1 1/2', tablet), '1 1/2 tablets');
    expect(doseText('1-2', tablet), '1-2 tablets');
    expect(doseText('5', ml), '5 mL');
    expect(doseText('10', unit), '10 units');
    expect(doseText('2', doseTypeOf('patch')!), '2 patches');
  });

  test('a saved text is read only when all of it is one amount and one type', () {
    expect(parseDose('2 Tablets'), (amount: '2', type: tablet));
    expect(parseDose('40 mg'), (amount: '40', type: doseTypeOf('mg')!));
    expect(parseDose('10 units'), (amount: '10', type: unit));
    expect(parseDose('2 L/min'), (amount: '2', type: doseTypeOf('l_min')!));
    for (final t in ['1 tab in the morning', 'one tablet', '20', '10 mg/5 mL', '1 tab', '']) {
      expect(parseDose(t), isNull, reason: t);
    }
    // Every type reads back the text it writes.
    for (final t in kDoseTypes) {
      expect(parseDose(doseText('1', t)), (amount: '1', type: t));
      expect(parseDose(doseText('2', t)), (amount: '2', type: t));
    }
  });

  test('the same dose written differently is the same dose', () {
    expect(sameDose('1 Tablet', '1 tablet'), isTrue);
    expect(sameDose('5.0 mL', '5 ml'), isTrue);
    expect(sameDose('1 tablet', '2 tablets'), isFalse);
    expect(sameDose('1 tablet', '1 capsule'), isFalse);
    expect(sameDose('1 tab', '1 tablet'), isFalse); // not a known word: no guess
  });

  test('a number needs its type; an instruction does not', () {
    expect(doseProblem(form('1')), 'Choose the dose type.');
    expect(doseProblem(form('1', type: tablet)), isNull);
    expect(doseProblem(form('0', type: tablet)), 'The dose must be more than 0.');
    expect(doseProblem(form('per sliding scale')), isNull);
    expect(doseProblem(form('per sliding scale', type: unit)), isNull);
    expect(doseProblem(form('1 tab', type: tablet)), startsWith('Enter the dose as a number'));
  });

  test('"10 mg" typed in the box is taken only when mg is offered', () {
    final mg = doseTypeOf('mg')!;
    expect(doseProblem(form('10 mg')), isNull);
    expect(medicationDose(form('10 mg')), (text: '10 mg', amount: '10', type: mg));
    expect(doseProblem(form('10 mg', types: [tablet])), startsWith('Enter only the number'));
    expect(doseProblem(form('10 mg', type: tablet, types: [tablet])), startsWith('Enter only the number'));
  });

  test('a changed medication may keep the dose it was saved with', () {
    expect(doseProblem(form('20'), savedDose: '20'), isNull);
    expect(doseProblem(form('30'), savedDose: '20'), 'Choose the dose type.');
    expect(medicationFormError(form('20'), MedicationStatusType.changed, changingId: 1, savedDose: '20'), isNull);
    // Prefilled from "1 Tablet" and not touched: the saved text stays.
    expect(medicationDose(form('1', type: tablet), savedDose: '1 Tablet').text, '1 Tablet');
  });

  test('the body: text always, amount and type only for a backend that knows them', () {
    final old = medicationBody(form('2', type: tablet), MedicationStatusType.new_, ptId: 1, rxcui: '314076');
    expect(old['dose'], '2 tablets');
    expect(old.keys, isNot(anyOf(contains('doseAmount'), contains('doseType'), contains('rxcui'))));

    final now = medicationBody(form('2', type: tablet), MedicationStatusType.new_, ptId: 1, rxcui: '314076', doseFields: true);
    expect([now['dose'], now['doseAmount'], now['doseType'], now['rxcui']], ['2 tablets', '2', 'tablet', '314076']);

    final change = medicationBody(form('2', type: tablet), MedicationStatusType.changed, ptId: 1, rxcui: '314076', doseFields: true);
    expect(change.containsKey('rxcui'), isFalse);

    final text = medicationBody(form('per sliding scale', type: unit), MedicationStatusType.new_, ptId: 1, doseFields: true);
    expect(text['dose'], 'per sliding scale');
    expect(text.containsKey('doseAmount') || text.containsKey('doseType'), isFalse);
  });

  test('a search row and a medication row are read, with or without dose types', () {
    final rows = DrugOption.listFrom([
      {'name': 'lisinopril 10 mg Oral Tablet', 'rxcui': '314076', 'doseTypes': [{'code': 'tablet', 'label': 'tablet'}]},
      {'name': 'Multivitamin'},
      {'name': ''},
      'x',
    ]);
    expect(rows.map((r) => r.name), ['lisinopril 10 mg Oral Tablet', 'Multivitamin']);
    expect(rows.first.doseTypes, [tablet]);
    expect(rows.last.rxcui, isNull);
    expect(rows.last.doseTypes, isEmpty);
    // A type this app does not know keeps the label it came with.
    expect(DoseType.listFrom([{'code': 'kit', 'label': 'kit'}]).single.label, 'kit');

    final m = PocMedicationData.fromJson({'id': 1, 'dose': '1 tablet', 'doseAmount': '1', 'doseType': 'tablet', 'doseTypes': [{'code': 'tablet', 'label': 'tablet'}]});
    expect((m.doseAmount, m.doseType, m.doseTypes.length), ('1', tablet, 1));
    final before = PocMedicationData.fromJson({'id': 1, 'dose': '1 tablet'});
    expect((before.doseAmount, before.doseType, before.doseTypes.length), ('', null, 0));
  });
}
