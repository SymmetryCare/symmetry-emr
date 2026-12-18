import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visist_type_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_choices.dart';

VisitListData type(int id, String name, [List<int> eligible = const []]) =>
    VisitListData(
      visitId: id,
      typeOfVisit: name,
      serviceId: '',
      eligibleClinician: [
        for (final e in eligible)
          EligibleClinicianData(
              employeeTypeId: e, eligibleClinician: '', color: ''),
      ],
    );

void main() {
  const rn = 1, st = 4;
  final all = [
    type(1, 'Skilled Nursing Visit Note', [rn]),
    type(2, 'Speech Therapy Reassessment', [st]),
    type(3, 'Physician DME Request'),
    type(4, 'Physician Order'),
    type(5, 'DME Request'),
    type(6, 'Incident Report'),
    type(7, 'Care Coordination Note'),
    type(8, 'Skilled Nursing Discharge Summary (Non-Visit)', [rn]),
    type(9, 'Supervisory Visit'),
  ];

  test(
      'an RN visit offers only nursing visits and open ones, never orders or notes',
      () {
    final names =
        changeableVisitTypes(all, employeeTypeId: rn).map((t) => t.typeOfVisit);
    expect(names, ['Skilled Nursing Visit Note', 'Supervisory Visit']);
  });

  test('an ST visit gets its reassessment', () {
    final ids =
        changeableVisitTypes(all, employeeTypeId: st).map((t) => t.visitId);
    expect(ids, [2, 9]);
  });

  test('an unknown discipline still never gets an order or a non-visit note',
      () {
    final ids =
        changeableVisitTypes(all, employeeTypeId: 0).map((t) => t.visitId);
    expect(ids, [1, 2, 9]);
  });

  test('order and non-visit names', () {
    expect(isOrderVisitType('Physician DME Request'), isTrue);
    expect(isOrderVisitType('Physician Order'), isTrue);
    expect(isOrderVisitType('Skilled Nursing Visit Note'), isFalse);
    expect(isNonVisitVisitType('Care Coordination Note'), isTrue);
    expect(isNonVisitVisitType('OASIS RN Recert'), isFalse);
  });
}
