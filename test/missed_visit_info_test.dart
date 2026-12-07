import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/missed_visit_info.dart';

void main() {
  test('a ticked Other shows the text typed for it', () {
    final m = MissedVisitInfo.fromJson({
      'reason': 'Patient not home',
      'isAttemptedVisit': true,
      'actionsTaken': ['contacted_physician', 'other'],
      'actionsTakenOther': 'Left a voicemail with the neighbour',
      'notificationDate': '2026-12-07T00:00:00.000Z',
      'notificationTime': '10:30 AM',
      'individualsNotified': ['clinical_manager'],
      'notificationMethods': ['phone', 'other'],
      'notificationMethodOther': ' Portal message ',
    })!;
    expect(m.actionLabels, ['Contacted Physician', 'Other: Left a voicemail with the neighbour']);
    expect(m.methodLabels, ['Phone', 'Other: Portal message']);
    expect(m.individualLabels, ['Clinical Manager']);
    expect(m.notificationDate, DateTime(2026, 12, 7));
    expect(m.isAttemptedVisit, isTrue);
  });

  test('Other with no text, and no record', () {
    final m = MissedVisitInfo.fromJson({'actionsTaken': ['other'], 'actionsTakenOther': ''})!;
    expect(m.actionLabels, ['Other']);
    expect(MissedVisitInfo.fromJson(null), isNull);
  });
}
