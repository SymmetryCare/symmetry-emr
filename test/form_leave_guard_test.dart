import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_leave_guard.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

QuestionWrapper _question() => QuestionWrapper(
      question: QuestionDataModel.fromJson({
        'question_type_id': 470744004,
        'type': 'OPTION',
        'question_type': 'NON-COMPREHENSIVE',
        'title': 'Any MD/ER visits since last visit?',
        'dynamic_type': true,
        'question_options': [
          {'index': 0, 'label': 'No', 'value': 'No', 'selected': false},
          {'index': 1, 'label': 'Yes', 'value': 'Yes', 'selected': false},
        ],
      }),
    );

/// A section loaded into the provider, as the form screens do.
FormBuilderProvider _loaded() => FormBuilderProvider()..wrapperQuestions = [_question()];

/// The form, pushed over a page, with a Back button like OasisFormMapper's.
Widget _app(FormBuilderProvider provider, {String? viewOnlyReason}) =>
    ChangeNotifierProvider<FormBuilderProvider>.value(
      value: provider,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                const Text('chart'),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FormReadOnly(
                        reason: viewOnlyReason,
                        child: Scaffold(
                          body: FormEditWatcher(
                            child: Builder(
                              builder: (formContext) => Column(
                                children: [
                                  TextButton(
                                    onPressed: () async {
                                      if (!await confirmLeaveForm(formContext)) return;
                                      if (formContext.mounted) Navigator.pop(formContext);
                                    },
                                    child: const Text('Back'),
                                  ),
                                  const Text('form'),
                                  TextButton(
                                    // Answering a question.
                                    onPressed: () => provider.wrapperQuestions.first.toggleOption(1),
                                    child: const Text('answer Yes'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('open form'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

Future<void> _open(WidgetTester tester, FormBuilderProvider provider, {String? viewOnlyReason}) async {
  await tester.pumpWidget(_app(provider, viewOnlyReason: viewOnlyReason));
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
}

void main() {
  group('FormBuilderProvider.hasUnsavedChanges', () {
    test('false before the form is touched, true after an answer changes', () {
      final provider = _loaded();
      expect(provider.hasUnsavedChanges, isFalse);
      provider.markCleanIfStale();
      expect(provider.hasUnsavedChanges, isFalse);
      provider.wrapperQuestions.first.toggleOption(1);
      expect(provider.hasUnsavedChanges, isTrue);
    });

    test('a second touch keeps the first snapshot', () {
      final provider = _loaded()..markCleanIfStale();
      provider.wrapperQuestions.first.toggleOption(1);
      provider.markCleanIfStale();
      expect(provider.hasUnsavedChanges, isTrue);
    });

    test('saving the answers clears it; changing them again sets it', () {
      final provider = _loaded()..markCleanIfStale();
      provider.wrapperQuestions.first.toggleOption(1);
      final sent = provider.takeSnapshot();
      provider.markClean(sent);
      expect(provider.hasUnsavedChanges, isFalse);
      provider.wrapperQuestions.first.toggleOption(0);
      expect(provider.hasUnsavedChanges, isTrue);
    });

    test('an answer changed while the save was on its way stays unsaved', () {
      final provider = _loaded()..markCleanIfStale();
      provider.wrapperQuestions.first.toggleOption(1);
      final sent = provider.takeSnapshot();
      provider.wrapperQuestions.first.toggleOption(0);
      provider.markClean(sent);
      expect(provider.hasUnsavedChanges, isTrue);
    });

    test('loading another section starts clean', () {
      final provider = _loaded()..markCleanIfStale();
      provider.wrapperQuestions.first.toggleOption(1);
      provider.wrapperQuestions = [_question()];
      expect(provider.hasUnsavedChanges, isFalse);
    });
  });

  testWidgets('Back with nothing changed still asks', (tester) async {
    await _open(tester, _loaded());
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsOneWidget);
    expect(find.text("You're about to leave this form. Are you sure?"), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('chart'), findsOneWidget);
  });

  testWidgets('Back after an edit asks: Stay keeps the form, Leave closes it', (tester) async {
    await _open(tester, _loaded());
    await tester.tap(find.text('answer Yes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsOneWidget);
    expect(find.textContaining('Answers you have not saved will be lost.'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('chart'), findsOneWidget);
  });

  testWidgets('Back after the edit was saved still asks, without the warning', (tester) async {
    final provider = _loaded();
    await _open(tester, provider);
    await tester.tap(find.text('answer Yes'));
    await tester.pumpAndSettle();
    provider.markClean(); // what a successful save does

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsOneWidget);
    expect(find.textContaining('Answers you have not saved'), findsNothing);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('chart'), findsOneWidget);
  });

  testWidgets('a view-only form never asks', (tester) async {
    final provider = _loaded();
    await _open(tester, provider, viewOnlyReason: 'This document is no longer Pending.');
    await tester.tap(find.text('answer Yes'));
    await tester.pumpAndSettle();
    expect(provider.hasUnsavedChanges, isTrue);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsNothing);
    expect(find.text('chart'), findsOneWidget);
  });
}
