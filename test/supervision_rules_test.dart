import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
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
  final team = [_staff(1, 'RN'), _staff(2, 'PT'), _staff(4, 'MSW'), _staff(8, 'ST')];

  test('with a home health aide only the aide is listed, else the whole team', () {
    expect(supervisoryClinicians([...team, _staff(3, 'hha ')]).map((c) => c.employeeId), [3]);
    expect(supervisoryClinicians(team).map((c) => c.employeeId), [1, 2, 4, 8]);
    expect(supervisoryClinicians(const []), isEmpty);
  });

  test('due every 14 days with a home health aide, else every 30', () {
    expect(supervisionIntervalDays([...team, _staff(3, 'HHA')]), 14);
    expect(supervisionIntervalDays([...team, _staff(5, 'PTA')]), 30);
    expect(supervisionIntervalDays(const []), 30);
  });

  test('the next visit comes with the clinician it is booked with', () {
    final f = SummaryFollowUp.fromJson({
      'patientId': 7,
      'lastReassessmentAt': '2026-12-03T10:00:00.000Z',
      'nextReassessment': {
        'visitId': 55,
        'at': '2026-12-07T09:30:00.000Z',
        'employeeId': 12,
        'clinicianName': 'Charles Baker',
        'clinicianImgUrl': 'https://x/y.png',
        'employeeTypeAbbreviation': 'PT',
        'employeeTypeColor': '#F28B82',
      },
      'nextSupervisory': null,
    });
    expect(f.nextReassessment!.at, DateTime(2026, 12, 7));
    expect(f.nextReassessment!.clinicianName, 'Charles Baker');
    expect(f.nextReassessment!.employeeTypeAbbreviation, 'PT');
    expect(f.nextSupervisory, isNull);
    expect(SummaryNextVisit.fromJson({'visitId': 1}), isNull);
  });
}
