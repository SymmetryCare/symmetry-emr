import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';

void main() {
  ClinicianAlertData alert(int id, {bool reviewed = false, String? created, String? reviewedAt}) =>
      ClinicianAlertData.fromJson({
        'alert_id': id,
        'alert_resolve': reviewed,
        'created_at': created,
        'resolved_at': reviewedAt,
      });

  test('the Alerts screen keeps reviewed alerts as history, below the open ones', () {
    final shown = alertHistory([
      alert(1, created: '2026-12-01T10:00:00Z'),
      alert(2, reviewed: true, created: '2026-12-10T10:00:00Z', reviewedAt: '2026-12-11T10:00:00Z'),
      alert(3, created: '2026-12-05T10:00:00Z'),
      alert(4, reviewed: true, created: '2026-11-01T10:00:00Z', reviewedAt: '2026-12-20T10:00:00Z'),
    ]);
    // Open: newest first. Reviewed: latest reviewed first.
    expect(shown.map((a) => a.alertId), [3, 1, 4, 2]);
  });

  test('no dates: newest id first', () {
    expect(alertHistory([alert(1), alert(2)]).map((a) => a.alertId), [2, 1]);
  });
}
