// Run with: flutter test --platform chrome
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/form_data_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/picker_field.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_box.dart';

Map<String, dynamic> _question(int id) => Map<String, dynamic>.from(
    (FormDataStartOfCare.infusionLabDrawn['questions'] as List)
        .firstWhere((q) => q['question_type_id'] == id) as Map);

Future<void> _pump(WidgetTester tester, Widget child, double width) async {
  tester.view.physicalSize = const Size(1440, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ScreenUtilInit(
    designSize: const Size(360, 690),
    builder: (_, __) => MaterialApp(
      theme: ThemeData(fontFamily: 'Fira_Sans'),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
              width: width, child: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  ));
  await tester.pump();
}

void main() {
  // 440 is the half-width card with the comments open, 510 with them closed.
  for (final width in [440.0, 510.0]) {
    testWidgets('Venous Access dates have room for the date at $width px',
        (tester) async {
      await _pump(
          tester,
          StaticQuestionBox(
            questionWrapper: QuestionWrapper(
                question: QuestionDataModel.fromJson(_question(10026003))),
            templetName: '',
          ),
          width);
      expect(tester.takeException(), isNull);
      final fields = find.byType(PickerField);
      expect(fields, findsWidgets);
      for (var i = 0; i < fields.evaluate().length; i++) {
        expect(tester.getSize(fields.at(i)).width,
            greaterThanOrEqualTo(PickerField.dateWidth - 1));
      }
    });
  }

  testWidgets('A picked date shows in the field', (tester) async {
    await _pump(
        tester,
        StaticQuestionBox(
          questionWrapper: QuestionWrapper(
              question: QuestionDataModel.fromJson(_question(10026003))),
          templetName: '',
        ),
        440);
    await tester.tap(find.byType(PickerField).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^\d\d/15/\d{4}$')), findsOneWidget);
  });

  testWidgets('A very narrow field drops the icon, not the date',
      (tester) async {
    await _pump(tester,
        PickerField(value: '12/24/2026', onTap: () {}), 88);
    expect(find.text('12/24/2026'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
