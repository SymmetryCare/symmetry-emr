import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_autosave.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

/// Task 4.1: the open form saves itself 2 seconds after the user stops typing.
void main() {
  group('FormAutosave', () {
    late DateTime now;
    late String? answers;
    late List<String?> saved;
    late String? Function() result;

    FormAutosave autosave() => FormAutosave(
          unsavedAnswers: () => answers,
          save: () async {
            saved.add(answers);
            final r = result();
            if (r == null) answers = null; // saved: nothing left unsaved
            return r;
          },
          now: () => now,
        );

    setUp(() {
      now = DateTime(2027, 1, 4, 10, 42);
      answers = null;
      saved = [];
      result = () => null;
    });

    void wait(int seconds) => now = now.add(Duration(seconds: seconds));

    test('nothing changed: nothing saved', () async {
      final a = autosave();
      await a.check();
      wait(5);
      await a.check();
      expect(saved, isEmpty);
      expect(a.status, AutosaveStatus.idle);
    });

    test('saves 2 seconds after the last change, not while typing', () async {
      final a = autosave();
      answers = 'D';
      await a.check();
      wait(1);
      answers = 'Dr';
      await a.check();
      wait(1);
      answers = 'Dr.';
      await a.check();
      wait(1);
      await a.check();
      expect(saved, isEmpty, reason: 'one second since the last letter');
      wait(1);
      await a.check();
      expect(saved, ['Dr.']);
      expect(a.status, AutosaveStatus.saved);
      expect(a.savedAt, now);
      expect(autosaveLabel(a.status, savedAt: a.savedAt), 'Saved 10:42 AM');
    });

    test('a failed save says why, and is tried again on the next change', () async {
      final a = autosave();
      result = () => 'No connection';
      answers = 'Lee';
      await a.check();
      wait(2);
      await a.check();
      expect(a.status, AutosaveStatus.failed);
      expect(autosaveLabel(a.status, error: a.error), 'Not saved: No connection');
      wait(2);
      await a.check();
      expect(saved, hasLength(1), reason: 'same answers: waits before trying again');

      result = () => null;
      answers = 'Lee.';
      await a.check();
      wait(2);
      await a.check();
      expect(saved, ['Lee', 'Lee.']);
      expect(a.status, AutosaveStatus.saved);
    });

    test('the same failed answers are tried again after a while', () async {
      final a = autosave();
      result = () => 'Server error';
      answers = 'x';
      await a.check();
      wait(2);
      await a.check();
      wait(25);
      await a.check();
      expect(saved, hasLength(2));
    });

    test('flush saves at once (Back, another page)', () async {
      final a = autosave();
      answers = 'last letter';
      expect(await a.flush(), isTrue);
      expect(saved, ['last letter']);
      expect(await a.flush(), isTrue, reason: 'nothing left to save');
      expect(saved, hasLength(1));

      result = () => 'Server error';
      answers = 'more';
      expect(await a.flush(), isFalse);
    });
  });

  test('labels', () {
    expect(autosaveLabel(AutosaveStatus.idle), '');
    expect(autosaveLabel(AutosaveStatus.saving), 'Saving…');
    expect(autosaveLabel(AutosaveStatus.saved, savedAt: DateTime(2027, 1, 4, 0, 5)), 'Saved 12:05 AM');
    expect(autosaveLabel(AutosaveStatus.saved, savedAt: DateTime(2027, 1, 4, 15, 30)), 'Saved 3:30 PM');
  });

  group('FormBuilderProvider', () {
    FormBuilderProvider provider() => FormBuilderProvider()
      ..setQuestions([
        for (final q in (FormDataPhysicianOrder.physicianOrder['questions'] as List))
          QuestionDataModel.fromJson(Map<String, dynamic>.from(q as Map)),
      ]);

    test('unsaved answers only once something changed after the first touch', () {
      final p = provider();
      expect(p.unsavedAnswers, isNull, reason: 'not touched yet');
      p.markCleanIfStale();
      expect(p.unsavedAnswers, isNull);
      p.wrapperQuestions.last.subQuestionWrappers.first.setOption(0);
      expect(p.unsavedAnswers, isNotNull);
      expect(p.hasUnsavedChanges, isTrue);
    });

    test('a save that ends after another section opened marks nothing saved', () {
      final p = provider();
      p.markCleanIfStale();
      p.wrapperQuestions.last.subQuestionWrappers.first.setOption(0);
      final snapshot = p.takeSnapshot();
      p.markCleanIfCurrent(snapshot);
      expect(p.hasUnsavedChanges, isFalse);

      final old = p.takeSnapshot();
      final next = provider(); // another section's questions
      p.setQuestions([
        for (final w in next.wrapperQuestions) w.question,
      ]);
      p.markCleanIfStale();
      p.wrapperQuestions.last.subQuestionWrappers.first.setOption(1);
      p.markCleanIfCurrent(old);
      expect(p.hasUnsavedChanges, isTrue);
    });
  });
}
