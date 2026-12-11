import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/emr_announcement_data.dart';

ClinicianAlertDataDashboard _a(int id, String type) => ClinicianAlertDataDashboard(
      alertId: id,
      alertHeading: 'Heading $id',
      alertBody: 'Body $id',
      alertType: type,
      alertResolve: false,
      fkPtId: 0,
      createdAt: '',
      clinicians: const [],
    );

void main() {
  test('the Announcements card keeps broadcasts only, in order', () {
    final shown = announcementsOnly([
      _a(1, 'patient'),
      _a(2, 'broadcast'),
      _a(3, 'visit'),
      _a(4, 'discipline'),
      _a(5, 'Broadcast'),
      _a(6, '--'),
    ]);
    expect(shown.map((a) => a.alertId), [2, 5]);
  });
}
