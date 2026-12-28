import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';

// Forms the backend can send for a ROC in the recert window (task 2.4) and
// for a missed ROC (task 2.5): each must have its sections on the frontend.
void main() {
  void hasSections(int formId, {int atLeast = 1}) {
    final form = formMapper[formId];
    expect(form, isNotNull, reason: 'form $formId is not mapped');
    expect(form!.length, greaterThanOrEqualTo(atLeast), reason: 'form $formId');
    for (final section in form.values) {
      expect((section as Map)['questions'], isNotEmpty,
          reason: 'form $formId, ${section['title']}');
    }
  }

  test('ROC/Recert: RN 10, PT 11, OT 12, ST 13, with every OASIS section', () {
    for (final id in [10, 11, 12, 13]) {
      hasSections(id, atLeast: 30);
    }
  });

  test('ROC/Recert has the frequency question of its discipline', () {
    expect([100313008, 110348008, 120383008, 130416008].map((q) => frequencyQuestionDiscipline[q]),
        ['SN', 'PT', 'OT', 'ST']);
  });

  test('non-visit discharge OASIS 14-17 and summaries 18-22', () {
    for (var id = 14; id <= 22; id++) {
      hasSections(id);
    }
  });
}
