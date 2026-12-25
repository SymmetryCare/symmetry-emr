// Run with: flutter test --platform chrome
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/form_data_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_box.dart';

Map<String, dynamic> _question(int id) => Map<String, dynamic>.from(
    (FormDataStartOfCare.integumentary['questions'] as List)
        .firstWhere((q) => q['question_type_id'] == id) as Map);

/// Words painted on more than one line.
List<String> _brokenWords(WidgetTester tester) => [
      for (final element in find.byType(RichText).evaluate())
        if (element.renderObject case final RenderParagraph p)
          for (final word
              in RegExp(r'[A-Za-z]{2,}').allMatches(p.text.toPlainText()))
            if (p
                    .getBoxesForSelection(TextSelection(
                        baseOffset: word.start, extentOffset: word.end))
                    .where((box) => box.right - box.left > 1)
                    .map((box) => (box.top / 4).round())
                    .toSet()
                    .length >
                1)
              word[0]!,
    ];

void main() {
  // 510 is the half-width card on a 1440 desktop; 1020 the full-width one.
  for (final width in [420.0, 510.0, 700.0, 1020.0]) {
    testWidgets('Skin history labels keep their words whole at $width px',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final wrapper = QuestionWrapper(
          question: QuestionDataModel.fromJson(_question(10019001)));
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, __) => MaterialApp(
          theme: ThemeData(fontFamily: 'Fira_Sans'),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: SingleChildScrollView(
                  child: StaticQuestionBox(
                      questionWrapper: wrapper, templetName: ''),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
          find.textContaining('Melanoma', findRichText: true), findsOneWidget);
      expect(_brokenWords(tester), isEmpty);
    });
  }
}
