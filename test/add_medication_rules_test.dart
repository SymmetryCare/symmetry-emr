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

  group('medication changes need one order', () {
    test('a discontinued medication needs an order too', () {
      expect(medicationNeedsOrder(med(1, status: 'discontinued'), {}), isTrue);
      expect(medicationNeedsOrder(med(1, status: 'discontinued'), {1}), isFalse);
    });
    test('discontinued here stays on the list for its order', () {
      final gone = med(2, status: 'discontinued');
      expect(currentMedications([med(1), gone]).map((m) => m.id), [1]);
      expect(currentMedications([med(1), gone], keep: {2: gone}).map((m) => m.id), [1, 2]);
      // Not in the server's list (it leaves discontinued ones out): the kept copy.
      expect(currentMedications([med(1)], keep: {2: gone}).map((m) => m.id), [1, 2]);
    });
    test('only changes made here without an order keep the popup open', () {
      final listed = [med(1, pocStatus: 'new'), med(2, pocStatus: 'new'), med(3), med(4, status: 'discontinued')];
      expect(unorderedChanges(listed, {1, 3, 4}, {}), [1, 4]);
      expect(unorderedChanges(listed, {1, 3, 4}, {1, 4}), isEmpty);
      expect(unorderedChanges(listed, {}, {}), isEmpty);
    });
    test('discontinuing needs the ticked medication and its End Date', () {
      const blank = MedicationForm(name: '', startDate: '', endDate: '', dose: '', frequency: '', indication: '', specialInstructions: '', purpose: false, directions: false, sideEffects: false);
      expect(medicationFormError(blank, MedicationStatusType.discontinued), contains('Tick the one'));
      expect(medicationFormError(blank, MedicationStatusType.discontinued, changingId: 1), contains('End Date'));
      const dated = MedicationForm(name: '', startDate: '', endDate: '12/18/2026', dose: '', frequency: '', indication: '', specialInstructions: '', purpose: false, directions: false, sideEffects: false);
      expect(medicationFormError(dated, MedicationStatusType.discontinued, changingId: 1), isNull);
    });
  });

  test('each medication keeps its latest order and the form it is in', () {
    final orders = medicationOrdersFrom([
      {'type': 'medication_change', 'relatedId': 5, 'patientFormId': 900, 'createdAt': '2026-12-18T15:00:00.000Z'},
      {'type': 'medication_add', 'relatedId': 5, 'patientFormId': 800, 'createdAt': '2026-12-01T15:00:00.000Z'},
      {'type': 'medication_add', 'relatedId': 6, 'patientFormId': null, 'createdAt': 'x'},
      {'type': 'poc_change', 'relatedId': 7},
    ]);
    expect(orders.keys, [5, 6]);
    expect(orders[5]!.patientFormId, 900);
    expect(orders[5]!.label, startsWith('Order created 12/1'));
    expect(orders[6]!.patientFormId, isNull);
    expect(orders[6]!.label, 'Order created');
  });

  test('Create Order names the ticked medications that already have one', () {
    final orders = {5: MedicationOrderInfo(createdAt: DateTime(2026, 12, 18))};
    expect(alreadyOrderedMessage([med(5)], orders),
        'Lasix (12/18/2026) already has an order. See it in the chart under Physician Orders.');
    expect(alreadyOrderedMessage([med(5), med(6)], orders), startsWith('Lasix (12/18/2026), Lasix already have an order.'));
  });

  test('a medication popup badge shows its Plan of Care status', () {
    expect(medicationTagLabel('new'), 'NEW');
    expect(medicationTagLabel('changed'), 'CHANGED');
    expect(medicationTagLabel('existing'), 'EXISTING');
    expect(medicationTagLabel(''), '');
  });
}
