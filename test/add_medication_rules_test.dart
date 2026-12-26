import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

final ordered = MedicationOrderInfo(patientFormId: 900, createdAt: DateTime.utc(2026, 12, 18, 15));
Map<int, MedicationOrderInfo> orderFor(Set<int> ids) => {for (final id in ids) id: ordered};

PocMedicationData med(int id, {String pocStatus = 'existing', String status = 'active', String orderDueAt = ''}) => PocMedicationData(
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
      orderDueAt: orderDueAt,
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
    const f = MedicationForm(name: 'A', startDate: '12/01/2026', endDate: '', dose: '1 tablet', frequency: 'd', indication: 'x');
    expect(medicationFormError(f, MedicationStatusType.new_), isNull);
    expect(medicationBody(f, MedicationStatusType.new_, ptId: 1).containsKey('endDate'), isFalse);
  });

  test('end date before start date is refused', () {
    const f = MedicationForm(name: 'A', startDate: '12/05/2026', endDate: '12/01/2026', dose: '1 tablet', frequency: 'd', indication: 'x');
    expect(medicationFormError(f, MedicationStatusType.new_), 'End Date is before Start Date.');
  });

  test('changed needs one ticked medication, and may leave the dates blank', () {
    const f = MedicationForm(name: 'A', startDate: '', endDate: '', dose: '1 tablet', frequency: 'd', indication: 'x');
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
    const f = MedicationForm(name: 'A', startDate: '', endDate: '', dose: '1 tablet', frequency: 'd', indication: 'x', purpose: true);
    final b = medicationBody(f, MedicationStatusType.changed, ptId: 42);
    expect(b.containsKey('patientId'), isFalse);
    expect(b.containsKey('pocStatus'), isFalse);
    expect(b.containsKey('startDate'), isFalse);
    expect(b['purpose'], 'Reviewed with patient');
  });

  test('every medication added without an order needs one (2.1.1)', () {
    expect(medicationNeedsOrder(med(1, pocStatus: 'new'), {}), isTrue);
    expect(medicationNeedsOrder(med(1, pocStatus: 'new'), orderFor({1})), isFalse);
    expect(medicationNeedsOrder(med(1), {}), isTrue); // Existing
    expect(medicationNeedsOrder(med(1), orderFor({1})), isFalse);
    expect(medicationNeedsOrder(med(1, pocStatus: 'changed'), {}), isTrue);
    expect(medicationOrder(med(1, pocStatus: 'changed')).type, 'medication_change');
    expect(medicationOrder(med(1, pocStatus: 'new')).summary, 'Add Lasix, 20 mg, Daily');
  });

  test('discontinued medications are not listed', () {
    expect(currentMedications([med(1), med(2, status: 'discontinued'), med(3, status: 'on_hold')]).map((m) => m.id), [1, 3]);
  });

  group('medication changes need one order', () {
    test('a discontinued medication needs an order too', () {
      expect(medicationNeedsOrder(med(1, status: 'discontinued'), {}), isTrue);
      expect(medicationNeedsOrder(med(1, status: 'discontinued'), orderFor({1})), isFalse);
    });
    test('discontinued here stays on the list for its order', () {
      final gone = med(2, status: 'discontinued');
      expect(currentMedications([med(1), gone]).map((m) => m.id), [1]);
      expect(currentMedications([med(1), gone], keep: {2: gone}).map((m) => m.id), [1, 2]);
      // Not in the server's list (it leaves discontinued ones out): the kept copy.
      expect(currentMedications([med(1)], keep: {2: gone}).map((m) => m.id), [1, 2]);
    });
    test('any medication that shows Needs order keeps the popup open (5.1.1)', () {
      final listed = [med(1, pocStatus: 'new'), med(2, pocStatus: 'changed'), med(3), med(4, status: 'discontinued')];
      expect(medicationsNeedingOrder(listed, {}), [1, 2, 3, 4]);
      expect(medicationsNeedingOrder(listed, orderFor({1, 2, 3, 4})), isEmpty);
      // Existing (3) shows Needs order but does not keep the popup open.
      expect(medicationsBlockingClose(listed, {}), [1, 2, 4]);
      expect(medicationsBlockingClose([med(3)], {}), isEmpty);
      expect(medicationsBlockingClose(listed, orderFor({1, 2, 4})), isEmpty);
      // An Existing medication discontinued here still needs its order first.
      expect(medicationsBlockingClose([med(5, status: 'discontinued')], {}), [5]);
    });
    test('a name, dose or frequency change after the order needs a new one (5.1.4)', () {
      final before = med(1, pocStatus: 'changed', orderDueAt: '2026-12-18T10:00:00.000Z');
      final after = med(1, pocStatus: 'changed', orderDueAt: '2026-12-18T16:00:00.000Z');
      expect(orderCovering(before, orderFor({1})), isNotNull);
      expect(orderCovering(after, orderFor({1})), isNull);
      expect(medicationNeedsOrder(after, orderFor({1})), isTrue);
    });
    test('a changed medication: only its add order no longer covers it', () {
      final changed = med(1, pocStatus: 'changed');
      MedicationOrderInfo order(String type) =>
          MedicationOrderInfo(patientFormId: 900, createdAt: DateTime.utc(2026, 12, 18, 15), type: type);
      expect(orderCovering(changed, {1: order('medication_add')}), isNull);
      expect(orderCovering(changed, {1: order('medication_change')}), isNotNull);
      // Changed, ordered, then held: the hold order still covers it.
      expect(orderCovering(changed, {1: order('medication_hold')}), isNotNull);
      expect(medicationNeedsOrder(med(1, pocStatus: 'changed', status: 'on_hold'), {1: order('medication_hold')}), isFalse);
    });
    test('only name, dose or frequency make a change need an order (5.1.4)', () {
      MedicationForm f({String dose = '20 mg', String frequency = 'Daily', String indication = 'Edema', String end = ''}) =>
          MedicationForm(name: 'Lasix', startDate: '', endDate: end, dose: dose, frequency: frequency, indication: indication, specialInstructions: 'with food');
      expect(changeNeedsOrder(med(1), f()), isFalse);
      expect(changeNeedsOrder(med(1), f(indication: 'Swelling', end: '01/01/2027')), isFalse);
      expect(changeNeedsOrder(med(1), f(dose: '40 mg')), isTrue);
      expect(changeNeedsOrder(med(1), f(frequency: 'Twice daily')), isTrue);
    });
    test('a new or existing medication with no order can be deleted (5.1.5)', () {
      expect(canDeleteMedication(med(1, pocStatus: 'new'), {}), isTrue);
      expect(canDeleteMedication(med(1, pocStatus: 'new'), orderFor({1})), isFalse);
      expect(canDeleteMedication(med(1), {}), isTrue);
      expect(canDeleteMedication(med(1), orderFor({1})), isFalse);
      expect(canDeleteMedication(med(1, status: 'discontinued'), {}), isFalse);
      expect(canDeleteMedication(med(1, pocStatus: 'changed'), {}), isFalse);
      expect(canDeleteMedication(med(1, pocStatus: 'new', status: 'discontinued'), {}), isFalse);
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
    // A row with no Physician Order form (a deleted order's rows are left out
    // by the server) is not an order: the medication needs one again.
    expect(orders.keys, [5]);
    expect(orders[5]!.patientFormId, 900);
    expect(orders[5]!.label, startsWith('Order created 12/1'));
    expect(const MedicationOrderInfo().label, 'Order created');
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
