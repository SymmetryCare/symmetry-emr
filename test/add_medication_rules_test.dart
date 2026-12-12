import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

PocMedicationData med(int id, {String pocStatus = 'existing', String status = 'active'}) => PocMedicationData(
      id: id,
      name: 'Lasix',
      dose: '20 mg',
      frequency: 'Daily',
      route: 'Oral',
      indication: 'Edema',
      specialInstructions: '',
      startDate: '2026-11-02',
      pocStatus: pocStatus,
      isHighRisk: false,
      isPrn: false,
      status: status,
    );

const full = MedicationForm(
  name: ' Lasix 20 mg Tablet ',
  startDate: '12/01/2026',
  endDate: '01/24/2027',
  dose: '20 mg',
  frequency: 'Once daily',
  indication: 'Edema',
);

void main() {
  test('dates convert both ways and reject impossible days', () {
    expect(isoFromUsDate('12/01/2026'), '2026-12-01');
    expect(isoFromUsDate('2/30/2026'), isNull);
    expect(isoFromUsDate('2026-12-01'), isNull);
    expect(usFromIsoDate('2026-11-02T00:00:00.000Z'), '11/02/2026');
    expect(usFromIsoDate(''), '');
  });

  test('a new medication needs every starred field', () {
    expect(medicationFormError(full, MedicationStatusType.new_), isNull);
    const blank = MedicationForm(name: '', startDate: '', endDate: '', dose: '', frequency: '', indication: '');
    expect(medicationFormError(blank, MedicationStatusType.existing),
        'Enter Medication, Start Date, Dose, Frequency, Indication.');
  });

  test('end date is optional', () {
    const f = MedicationForm(name: 'A', startDate: '12/01/2026', endDate: '', dose: '1', frequency: 'd', indication: 'x');
    expect(medicationFormError(f, MedicationStatusType.new_), isNull);
    expect(medicationBody(f, MedicationStatusType.new_, ptId: 1).containsKey('endDate'), isFalse);
  });

  test('end date before start date is refused', () {
    const f = MedicationForm(name: 'A', startDate: '12/05/2026', endDate: '12/01/2026', dose: '1', frequency: 'd', indication: 'x');
    expect(medicationFormError(f, MedicationStatusType.new_), 'End Date is before Start Date.');
  });

  test('changed needs one ticked medication, and may leave the dates blank', () {
    const f = MedicationForm(name: 'A', startDate: '', endDate: '', dose: '1', frequency: 'd', indication: 'x');
    expect(medicationFormError(f, MedicationStatusType.changed), 'Tick the one current medication you are changing.');
    expect(medicationFormError(f, MedicationStatusType.changed, changingId: 7), isNull);
  });

  test('the add body carries the patient, status and ISO dates', () {
    final b = medicationBody(full, MedicationStatusType.existing, ptId: 42);
    expect(b['patientId'], 42);
    expect(b['pocStatus'], 'existing');
    expect(b['name'], 'Lasix 20 mg Tablet');
    expect(b['startDate'], '2026-12-01');
    expect(b['endDate'], '2027-01-24');
    expect(b.containsKey('purpose'), isFalse);
    expect(medicationBody(full, MedicationStatusType.new_, ptId: 42)['pocStatus'], 'new');
  });

  test('the change body leaves out the patient, status and blank dates', () {
    const f = MedicationForm(name: 'A', startDate: '', endDate: '', dose: '1', frequency: 'd', indication: 'x', purpose: true);
    final b = medicationBody(f, MedicationStatusType.changed, ptId: 42);
    expect(b.containsKey('patientId'), isFalse);
    expect(b.containsKey('pocStatus'), isFalse);
    expect(b.containsKey('startDate'), isFalse);
    expect(b['purpose'], 'Reviewed with patient');
  });

  test('new or changed medications without an order need one', () {
    expect(medicationNeedsOrder(med(1, pocStatus: 'new'), {}), isTrue);
    expect(medicationNeedsOrder(med(1, pocStatus: 'new'), {1}), isFalse);
    expect(medicationNeedsOrder(med(1), {}), isFalse);
    expect(medicationOrder(med(1, pocStatus: 'changed')).type, 'medication_change');
    expect(medicationOrder(med(1, pocStatus: 'new')).summary, 'Add Lasix, 20 mg, Daily');
  });

  test('discontinued medications are not listed', () {
    expect(currentMedications([med(1), med(2, status: 'discontinued'), med(3, status: 'on_hold')]).map((m) => m.id), [1, 3]);
  });
}
