import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_leave_guard.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_page_nav.dart';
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

/// A form of [count] pages, like OasisFormMapper: the open page inside a
/// FormPageScope, Previous page at the top, the nav row at the bottom.
class _Pages extends StatefulWidget {
  const _Pages({required this.count, required this.provider});
  final int count;
  final FormBuilderProvider provider;
  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  int index = 0;

  @override
  Widget build(BuildContext context) => FormPageScope(
        index: index,
        count: widget.count,
        onPrevious: () => setState(() => index--),
        onNext: () => setState(() => index++),
        child: FormEditWatcher(
          child: Column(
            children: [
              const FormPageButton(next: false),
              Text('page ${index + 1}'),
              TextButton(
                onPressed: () => widget.provider.wrapperQuestions.first.toggleOption(1),
                child: const Text('answer Yes'),
              ),
              const FormPageNavRow(child: Text('Cancel  Save  Submit')),
            ],
          ),
        ),
      );
}

Widget _app(int count, FormBuilderProvider provider, {String? viewOnlyReason}) =>
    ChangeNotifierProvider<FormBuilderProvider>.value(
      value: provider,
      child: MaterialApp(
        home: Scaffold(
          body: FormReadOnly(
            reason: viewOnlyReason,
            child: _Pages(count: count, provider: provider),
          ),
        ),
      ),
    );

FormBuilderProvider _loaded() => FormBuilderProvider()..wrapperQuestions = [_question()];

void main() {
  testWidgets('a form of one page shows no Previous / Next page', (tester) async {
    await tester.pumpWidget(_app(1, _loaded()));
    expect(find.text(FormPageButton.previousLabel), findsNothing);
    expect(find.text(FormPageButton.nextLabel), findsNothing);
    expect(find.text('Cancel  Save  Submit'), findsOneWidget);
  });

  testWidgets('Previous at the top and bottom, Next at the bottom; ends greyed',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(3, _loaded()));
    expect(find.text(FormPageButton.previousLabel), findsNWidgets(2));
    expect(find.text(FormPageButton.nextLabel), findsOneWidget);
    expect(find.text('page 1'), findsOneWidget);

    // First page: Previous does nothing.
    await tester.tap(find.text(FormPageButton.previousLabel).first);
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);

    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('page 3'), findsOneWidget);
    // Last page: Next does nothing.
    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('page 3'), findsOneWidget);

    // The top one and the bottom one both go back.
    await tester.tap(find.text(FormPageButton.previousLabel).first);
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
    await tester.tap(find.text(FormPageButton.previousLabel).last);
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);
  });

  testWidgets('narrow footer keeps actions and page navigation visible',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(3, _loaded()));

    final actions = tester.getRect(find.text('Cancel  Save  Submit'));
    final next = tester.getRect(find.text(FormPageButton.nextLabel));
    expect(actions.top, greaterThan(next.bottom));
    expect(actions.left, greaterThanOrEqualTo(0));
    expect(actions.right, lessThanOrEqualTo(320));

    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unsaved answers: asks before changing page; Stay keeps it',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(3, _loaded()));
    await tester.tap(find.text('answer Yes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('Leave this page?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('page 1'), findsOneWidget);

    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
  });

  testWidgets('a view-only form moves between pages without asking',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(2, _loaded(), viewOnlyReason: 'No longer Pending.'));
    await tester.tap(find.text('answer Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(FormPageButton.nextLabel));
    await tester.pumpAndSettle();
    expect(find.text('Leave this page?'), findsNothing);
    expect(find.text('page 2'), findsOneWidget);
  });
}
