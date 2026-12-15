import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/supervisory_note/form_data_supervisory_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

void main() {
  QuestionWrapper note() => QuestionWrapper(
        question: QuestionDataModel.fromJson(Map<String, dynamic>.from(
            (FormDataSupervisoryNote.supervision['questions'] as List).first as Map)),
      );

  test('every row but the follow-up text is required', () {
    final q = note();
    final missing = supervisoryNoteMissing([q]);
    expect(missing, contains('Supervisory visit for:'));
    expect(missing, contains('Name:'));
    expect(missing.any((t) => t.startsWith('Indicate details')), isFalse);
    expect(missing.length, q.subQuestionWrappers.length - 1);
  });

  test('one answered row does not answer the others', () {
    final q = note();
    q.subQuestionWrappers.first.toggleOption(0);
    final missing = supervisoryNoteMissing([q]);
    expect(missing, isNot(contains('Supervisory visit for:')));
    expect(missing, contains('Present on this visit?'));
  });

  test('nothing missing once every required row is answered', () {
    final q = note();
    for (final row in q.subQuestionWrappers) {
      if (row.subQuestion.title.startsWith('Indicate details')) continue;
      if (row.subQuestion.title == 'Name:') {
        row.updateTextFieldValue(0, 'Maria');
      } else {
        row.toggleOption(0);
      }
    }
    expect(supervisoryNoteMissing([q]), isEmpty);
  });

  test('showRequired notifies once per change', () {
    final q = note();
    var calls = 0;
    q.addListener(() => calls++);
    q.showRequired = true;
    q.showRequired = true;
    expect(calls, 1);
    expect(supervisoryRowMissing(q.subQuestionWrappers.first), isTrue);
    q.subQuestionWrappers.first.toggleOption(0);
    expect(supervisoryRowMissing(q.subQuestionWrappers.first), isFalse);
  });
}
