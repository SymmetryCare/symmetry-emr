// Run with: flutter test --platform chrome
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/form_data_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_box.dart';

const _lobes = ['R Upper', 'R Middle', 'R Lower', 'L Upper', 'L Lower'];

Map<String, dynamic> _question(int id) => Map<String, dynamic>.from(
    (FormDataStartOfCare.respiratory['questions'] as List)
        .firstWhere((q) => q['question_type_id'] == id) as Map);

void main() {
  // 300-420: phone or a card beside the open comment panel; 510: half-width
  // card on a 1440 desktop; 1020: full-width card.
  for (final width in [300.0, 360.0, 420.0, 475.0, 510.0, 700.0, 1020.0]) {
    testWidgets('Lung Sounds shows every lobe in full at $width px',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final wrapper = QuestionWrapper(
          question: QuestionDataModel.fromJson(_question(10015004)));
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, __) => MaterialApp(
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

      for (final lobe in _lobes) {
        final found = find.text(lobe, findRichText: true);
        expect(found, findsAtLeastNWidgets(1), reason: lobe);
        for (final element in found.evaluate()) {
          final box = element.renderObject;
          if (box is! RenderParagraph) continue;
          expect(box.didExceedMaxLines, isFalse, reason: lobe);
          final left = box.localToGlobal(Offset.zero).dx;
          expect(left, greaterThanOrEqualTo(0), reason: lobe);
          expect(left + box.size.width, lessThanOrEqualTo(width), reason: lobe);
        }
      }
    });
  }
}
