import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_code.dart';

void main() {
  group('visitTypeCode', () {
    for (final (name, code) in [
      ('OASIS RN Start Of Care', 'SOC'),
      ('SOC', 'SOC'),
      ('Resumption of Care', 'ROC'),
      ('OASIS RN Recert', 'RECERT'),
      ('Speech Therapy Reassessment', 'REEVAL'),
      ('Physical Therapy Evaluation', 'EVAL'),
      ('Supervisory Visit', 'SUP'),
      ('PRN Visit', 'PRN'),
      ('Skilled Nursing Missed Visit Note', 'MISSED'),
      ('Skilled Nursing Visit Note', 'REVISIT'),
      ('Discharge (Non-Visit)', 'DC'),
      ('Home Safety Check', 'HSC'),
      ('', ''),
    ]) {
      test('"$name" → $code', () => expect(visitTypeCode(name), code));
    }
  });

  group("todayVisitStripCode: the visit type's own code on Today's Visits", () {
    for (final (name, code) in [
      ('OASIS RN Start Of Care', 'SOC'),
      ('Resumption of Care', 'ROC'),
      ('Physical Therapy Evaluation', 'EVAL'),
      ('Skilled Nursing Evaluation', 'EVAL'),
      ('OASIS RN Recert', 'RECERT'),
      ('Speech Therapy Reassessment', 'REEVAL'),
      ('PRN Visit', 'PRN'),
      ('Skilled Nursing Visit Note', 'REVISIT'),
      ('Supervisory Notes', 'SUPERVISORY'),
      ('Supervisory Visit', 'SUPERVISORY'),
      ('Discharge (Non-Visit)', 'DC'),
      ('Home Safety Check', 'REVISIT'),
      ('', 'REVISIT'),
    ]) {
      test('"$name" -> $code', () => expect(todayVisitStripCode(name), code));
    }
  });

  test('visit order of the day follows the start time, not the list order', () {
    final visits = [(id: 30, at: DateTime(2026, 12, 7, 11)), (id: 10, at: DateTime(2026, 12, 7, 9)), (id: 20, at: DateTime(2026, 12, 7, 10))];
    final order = visitOrderOfDay<({int id, DateTime at})>(visits, id: (v) => v.id, start: (v) => v.at);
    expect(order, {10: 1, 20: 2, 30: 3});
  });
}
