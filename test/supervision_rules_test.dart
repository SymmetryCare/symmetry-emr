import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/supervision_rules.dart';

VisitClinicianData _staff(int id, String abbr) => VisitClinicianData(
      employeeId: id,
      name: 'Person $id',
      imageUrl: '',
      phone: '',
      employeeTypeId: id,
      employeeTypeAbbreviation: abbr,
      employeeTypeColor: '#000000',
    );

void main() {
  final team = [
    _staff(1, 'RN'),
    _staff(2, 'PT'),
    _staff(3, 'hha '),
    _staff(4, 'MSW'),
    _staff(5, 'PTA'),
    _staff(6, 'LVN'),
    _staff(7, 'COTA'),
    _staff(8, 'ST'),
  ];

  test('lists only aides and assistants of the care team', () {
    expect(supervisedStaff(team).map((c) => c.employeeId), [3, 5, 6, 7]);
    expect(supervisedStaff([_staff(1, 'RN'), _staff(2, 'PT')]), isEmpty);
  });

  test('a home health aide is due every 14 days, assistants every 30', () {
    expect(supervisionIntervalDays([_staff(3, 'HHA')]), 14);
    expect(supervisionIntervalDays([_staff(5, 'PTA')]), 30);
    expect(supervisionIntervalDays([_staff(6, 'LVN'), _staff(7, 'COTA')]), 30);
    expect(supervisionIntervalDays(const []), 30);
  });
}
