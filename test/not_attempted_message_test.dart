import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/not_attempted_message.dart';

void main() {
  test('names how many questions are open and the first three', () {
    final m = notAttemptedMessage(['<b>Topic:</b>', 'Communicated via:', 'Discussion', 'Clinical Progress:', '']);
    expect(m, contains('5 questions are not answered yet'));
    expect(m, contains('• Topic:'));
    expect(m, contains('• Discussion'));
    expect(m, isNot(contains('Clinical Progress')));
    expect(m, contains('…and 2 more.'));
  });

  test('one question', () {
    expect(notAttemptedMessage(['Patient Signature']), contains('1 question is not answered yet'));
  });
}
