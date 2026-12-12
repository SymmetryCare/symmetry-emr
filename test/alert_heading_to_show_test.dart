import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';

ClinicianAlertData alert(String heading, String body) => ClinicianAlertData(
      alertId: 1,
      alertHeading: heading,
      alertBody: body,
      alertType: 'patient',
      alertResolve: false,
      createdAt: '',
      clinicians: const [],
    );

void main() {
  test('hides a heading the backend made from the text', () {
    expect(alert('Gate code 1234', 'Gate code 1234').headingToShow, isNull);
    expect(alert('Gate code 1234 call first', 'Gate code 1234\ncall first').headingToShow, isNull);
    final long = 'Call before arrival. ${'x' * 150}';
    expect(alert('${long.substring(0, 119)}…', long).headingToShow, isNull);
  });

  test('keeps a heading that was written', () {
    expect(alert('Fall risk', 'Use gait belt for all transfers.').headingToShow, 'Fall risk');
    expect(alert('', 'Use gait belt').headingToShow, isNull);
  });
}
