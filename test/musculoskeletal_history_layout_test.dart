import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10021001.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';

/// Musculoskeletal History labels, as in form_data_start_of_care.dart.
const _labels = [
  'No history', 'Recent Fracture (location)', 'Amputation:', 'Below Knee:',
  'R', 'L', 'Above Knee:', 'R', 'L', 'Upper Extremity :', 'R', 'L', 'Other',
  'Prosthesis/appliance', 'Atrophy', 'Decreased ROM', 'Paraplegia',
  'Shuffling/wide-based gait', 'Hemiplegia', 'Paresthesia', 'Quadriplegia',
  'Contractures', 'Swollen/painful joints', 'Weakness', 'Other',
];

SubQuestionWrapper _wrapper() => SubQuestionWrapper(
      subQuestion: StaticQuestionModel(
        id: 1,
        code: '',
        type: AnswerType.static,
        title: '',
        description: '',
        optionsAlignment: OptionsAlignment.horizontal,
        scrollAxisAlignment: OptionsAlignment.vertical,
        groupOptions: true,
        flags: const [],
        options: [
          for (var i = 0; i < _labels.length; i++)
            StaticOptionModel(
              index: i,
              label: _labels[i],
              value: '',
              selected: false,
              questionAnswerType: AnswerType.checkbox,
            ),
        ],
      ),
    );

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
                child: Question10021001_1(subQuestionWrapper: _wrapper()),
              ),
            ),
          ),
        ),
      ),
    );

/// Every label's text paints on one line.
void _expectNoWrappedLabels(WidgetTester tester) {
  final wrapped = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject! as RenderParagraph;
    final text = box.text.toPlainText().trim();
    if (text.isEmpty) continue;
    final lineHeight = box.getFullHeightForCaret(
          const TextPosition(offset: 0),
        ) ??
        20;
    if (box.size.height > lineHeight * 1.5) wrapped.add(text);
  }
  expect(wrapped, isEmpty, reason: 'labels wrapped: $wrapped');
}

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

  // The test font draws every glyph as a 14 px square (far wider than Fira
  // Sans), so this is a harder case than the app: if the measured columns
  // hold here, they hold with the real font. 480 = the half-width desktop
  // card in the screenshot.
  for (final width in [480.0, 560.0, 700.0, 900.0]) {
    testWidgets('no label wraps at $width px', (tester) async {
      await tester.pumpWidget(_app(width));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      _expectNoWrappedLabels(tester);
    });
  }
}
