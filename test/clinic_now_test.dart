import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/emr_announcement_data.dart';

void main() {
  ClinicianLocationData clinician({DateTime? clinicNow, DateTime? receivedAt}) => ClinicianLocationData(
        employeeId: 1,
        name: 'Jerry Price',
        latitude: 38.6,
        longitude: -121.4,
        clinicNow: clinicNow,
        receivedAt: receivedAt,
      );

  test("Optimize Routes' now is the clinic's clock, run on from when the server answered", () {
    // Server: 7:00 AM in Sacramento; the device (India) said 8:30 PM then.
    final device = DateTime(2026, 12, 21, 20, 30);
    final c = clinician(clinicNow: DateTime(2026, 12, 21, 7), receivedAt: device);
    expect(c.clinicNowAt(device.add(const Duration(minutes: 25))), DateTime(2026, 12, 21, 7, 25));
  });

  test('no clinicNow from the server: unknown (the device clock is used)', () {
    expect(clinician().clinicNowAt(), isNull);
  });
}
