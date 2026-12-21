import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10021002.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/skilled_nursing_visit_note/form_data_skilled_nursing_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

/// MD - Ordered Restrictions from the Skilled Nursing Visit Note.
QuestionWrapper _wrapper() {
  final questions =
      FormDataSkilledNursingVisitNote.musculoskeletal['questions'] as List;
  final json = questions.cast<Map<String, dynamic>>().firstWhere(
      (q) => (q['title'] as String? ?? '').contains('MD - Ordered'));
  return QuestionWrapper(question: QuestionDataModel.fromJson(json));
}

Widget _app(double width) => ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, __) => MaterialApp(
        theme: ThemeData(fontFamily: 'Fira_Sans'),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: SingleChildScrollView(
                child: Question10021002(questionWrapper: _wrapper()),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1440, 900);
    view.devicePixelRatio = 1;
  });
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  // 330 ≈ the card with the Comments panel open (screenshot); the test font
  // is wider than Fira Sans, so it is the harder case.
  for (final width in [260.0, 330.0, 480.0, 700.0, 900.0]) {
    testWidgets('every checkbox inside the card at $width px', (tester) async {
      await tester.pumpWidget(_app(width));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boxes = find.byType(Checkbox);
      expect(boxes, findsNWidgets(1 + 5 + 3 + 5 + 5));
      for (final e in boxes.evaluate()) {
        final r = tester.getRect(find.byWidget(e.widget));
        expect(r.right, lessThanOrEqualTo(width + 0.5),
            reason: 'checkbox at $r runs past $width');
      }
    });
  }
}
