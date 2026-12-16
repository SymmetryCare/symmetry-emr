import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';

void main() {
  test('reviewed alerts drop off the Alerts screen', () {
    ClinicianAlertData alert(int id, bool resolved) => ClinicianAlertData.fromJson({'alert_id': id, 'alert_resolve': resolved});
    final shown = openAlerts([alert(1, false), alert(2, true), alert(3, false)]);
    expect(shown.map((a) => a.alertId), [1, 3]);
  });
}
