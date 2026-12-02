import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';

void main() {
  test('reads counts and lists, times as wall-clock', () {
    final s = DashboardSummary.fromJson({
      'counts': {'recerts': 2, 'authorization': 1, 'lateDocumentation': 3, 'pendingDocumentation': 0},
      'recerts': [
        {
          'visitId': 5,
          'patientId': 9,
          'patientName': 'Ann Lee',
          'mrn': 1234,
          'patientImgUrl': null,
          'visitType': 'RECERT',
          'visitDateTimeFrom': '2026-12-03T07:00:00.000Z',
          'visitDateTimeTo': '2026-12-03T08:00:00.000Z',
        }
      ],
      'authorization': [
        {'patientId': 9, 'patientName': 'Ann Lee', 'mrn': 1234, 'insurance': 'Kaiser', 'authorizationStatus': 'Pending'}
      ],
      'lateDocumentation': [],
      'pendingDocumentation': [],
    });
    expect(s.recertsCount, 2);
    expect(s.lateCount, 3);
    expect(s.recerts.single.from!.hour, 7);
    expect(s.recerts.single.mrn, '1234');
    expect(s.authorization.single.status, 'Pending');
  });

  test('missing counts fall back to the list lengths', () {
    final s = DashboardSummary.fromJson({'recerts': [{}], 'authorization': []});
    expect(s.recertsCount, 1);
    expect(s.authorizationCount, 0);
  });
}
