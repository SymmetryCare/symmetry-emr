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
    expect(missing, contains('Name'));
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
      if (row.subQuestion.title == 'Name') {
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

  test('PT, OT and ST Supervisory Visits ask what the nurse asks, with their own assistants', () {
    Map<String, dynamic> form(Map<int, Map<String, dynamic>> items) => items[38]!;
    List rowsOf(Map<String, dynamic> f) => ((f['questions'] as List).first as Map)['questions'] as List;
    List<String> titles(Map<String, dynamic> f) => [for (final r in rowsOf(f)) (r as Map)['title'] as String];
    List<String> firstOptions(Map<String, dynamic> f) =>
        [for (final o in (rowsOf(f).first as Map)['options'] as List) (o as Map)['label'] as String];
    int questionId(Map<String, dynamic> f) => ((f['questions'] as List).first as Map)['question_type_id'] as int;

    final sn = FormDataSupervisoryNote.supervision;
    final pt = form(FormDataSupervisoryNote.ptDrawerItems);
    final ot = form(FormDataSupervisoryNote.otDrawerItems);
    final st = form(FormDataSupervisoryNote.stDrawerItems);
    for (final f in [pt, ot, st]) {
      expect(titles(f), titles(sn));
    }
    expect(firstOptions(sn), ['LVN', 'HHA']);
    expect(firstOptions(pt), ['PTA', 'HHA']);
    expect(firstOptions(ot), ['COTA', 'HHA']);
    expect(firstOptions(st), ['HHA']);
    expect([for (final f in [sn, pt, ot, st]) questionId(f)], [761146002, 771147002, 781148002, 791149002]);
    expect([for (final f in [sn, pt, ot, st]) f['title']], [for (final id in [76, 77, 78, 79]) supervisoryFormTitles[id]]);
    expect(isSupervisoryForm(78), isTrue);
    expect(isSupervisoryForm(80), isTrue);
    expect(supervisoryFormTitles[80], 'HHA Supervisory Assessment');
    expect(isSupervisoryForm(75), isFalse);
  });
}
