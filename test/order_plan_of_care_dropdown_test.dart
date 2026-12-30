import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/static_widgets/order_plan_of_care_dropdown.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_medications_popup.dart';

void main() {
  test('Allergies is found by its label, HTML or not', () {
    expect(isAllergiesOption('Allergies'), isTrue);
    expect(isAllergiesOption('<b> allergies </b>'), isTrue);
    expect(isAllergiesOption('Activities Permitted'), isFalse);
  });

  QuestionWrapper planOfCare() {
    final json = (FormDataPhysicianOrder.physicianOrder['questions'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((q) => q['question_type_id'] == orderPlanOfCareQuestionId);
    return QuestionWrapper(question: QuestionDataModel.fromJson(json));
  }

  final sections = <String>[];
  setUp(sections.clear);

  Future<List<int>> pump(WidgetTester tester, QuestionWrapper q) async {
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <int>[];
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, __) => MaterialApp(
      home: Scaffold(
        body: FormPatientScope(
          patientFormId: 42,
          formId: 73, // Physician Order: anchored menus
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 400,
              child: OrderPlanOfCareDropdown(
                subQuestionWrapper: q.subQuestionWrappers.first,
                openAllergies: (_, id) => opened.add(id),
                openSection: (_, id, section) => sections.add('$id $section'),
              ),
            ),
          ),
        ),
      ),
    )));
    return opened;
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.text('(Select)'));
    await tester.pumpAndSettle();
  }

  testWidgets('the menu has a search box that filters the options', (tester) async {
    await pump(tester, planOfCare());
    await openMenu(tester);
    expect(find.widgetWithText(TextField, 'Search'), findsOneWidget);
    expect(find.text('Safety Measures'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'aller');
    await tester.pumpAndSettle();
    expect(find.text('Allergies'), findsOneWidget);
    expect(find.text('Safety Measures'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No result found.'), findsOneWidget);
  });

  testWidgets('the search box stays on top while the options scroll', (tester) async {
    await pump(tester, planOfCare());
    await openMenu(tester);
    final before = tester.getRect(find.byType(TextField));
    await tester.drag(find.text('Diagnosis'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(TextField)), before);
  });

  testWidgets('picking Allergies opens Edit Allergies; View Allergies opens it again',
      (tester) async {
    final q = planOfCare();
    final opened = await pump(tester, q);
    expect(find.text('View Allergies'), findsNothing);
    await openMenu(tester);
    await tester.enterText(find.byType(TextField), 'aller');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allergies'));
    await tester.pumpAndSettle();
    expect(opened, [42]);
    expect(q.isAnswered, isTrue);
    await tester.tap(find.text('View Allergies'));
    await tester.pumpAndSettle();
    expect(opened, [42, 42]);
  });

  testWidgets('another Plan of Care item opens its section; its chip opens it again',
      (tester) async {
    final opened = await pump(tester, planOfCare());
    await openMenu(tester);
    await tester.tap(find.text('Diagnosis'));
    await tester.pumpAndSettle();
    expect(sections, ['42 diagnosis']);
    expect(opened, isEmpty);
    expect(find.text('View Allergies'), findsNothing);
    await tester.tap(find.text('Diagnosis')); // the chip
    await tester.pumpAndSettle();
    expect(sections, ['42 diagnosis', '42 diagnosis']);
  });

  test('every choice of the order form opens something', () {
    final options = planOfCare().subQuestionWrappers.first.subQuestion.options;
    expect(options, isNotEmpty);
    for (final o in options) {
      expect(isAllergiesOption(o.label) || pocSectionOfOrderOption(o.label) != null, isTrue,
          reason: '${o.label} opens nothing');
    }
  });

  List<String> chosen(QuestionWrapper q) => [
        for (final o in q.subQuestionWrappers.first.subQuestion.options)
          if (o.selected) o.label
      ];

  testWidgets('one order holds several items; each pick leaves the menu',
      (tester) async {
    final q = planOfCare();
    await pump(tester, q);
    for (final item in ['Allergies', 'DME', 'Interventions']) {
      await tester.tap(find.text(chosen(q).isEmpty ? '(Select)' : 'Add another item'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), item);
      await tester.pumpAndSettle();
      await tester.tap(find.text(item).last);
      await tester.pumpAndSettle();
    }
    expect(chosen(q), ['Allergies', 'DME', 'Interventions']);
    // The menu offers only what is not chosen yet.
    await tester.tap(find.text('Add another item'));
    await tester.pumpAndSettle();
    expect(find.text('DME'), findsOneWidget); // the chip only, not a menu row
    expect(find.text('Safety Measures'), findsOneWidget);
  });

  testWidgets('X takes an item off the order', (tester) async {
    final q = planOfCare();
    final options = q.subQuestionWrappers.first.subQuestion.options;
    q.subQuestionWrappers.first
      ..setOptionSelected(options.indexWhere((o) => o.label == 'DME'), true)
      ..setOptionSelected(options.indexWhere((o) => o.label == 'Goals'), true);
    await pump(tester, q);
    expect(find.text('Add another item'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove DME'));
    await tester.pumpAndSettle();
    expect(chosen(q), ['Goals']);
    await tester.tap(find.byTooltip('Remove Goals'));
    await tester.pumpAndSettle();
    expect(chosen(q), isEmpty);
    expect(q.isAnswered, isFalse);
    expect(find.text('(Select)'), findsOneWidget);
  });
}
