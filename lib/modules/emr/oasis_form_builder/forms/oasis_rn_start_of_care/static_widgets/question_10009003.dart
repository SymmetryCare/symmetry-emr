import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_radio_button.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question10009003 extends StatelessWidget {
  const Question10009003({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  static TextStyle get _labelStyle => FormBuilderTextStyle.normal10style
      .copyWith(fontWeight: FontWeight.w600, height: 1.3);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        final isSpeechTherapyPain = que.question.id == 390648003;
        return Column(
          children: [
            customHeight(isSpeechTherapyPain ? 10 : 14.h),
            LayoutBuilder(
              builder: (context, constraints) {
                final mobile = Responsive.isMobile(context);
                final group = que.subQuestionWrappers[0];
                final labelStyle = mobile
                    ? FormBuilderTextStyle.normal10style
                        .copyWith(fontWeight: FontWeight.w600)
                    : _labelStyle;
                final minItemWidth = _minItemWidth(
                  context,
                  group.subQuestion.options.map((option) => option.label),
                  labelStyle,
                );
                // Keep each face, label and radio together as the card narrows.
                final columns = [if (!mobile) 6, 3, 2, 1].firstWhere(
                  (count) =>
                      count == 1 ||
                      constraints.maxWidth >= count * minItemWidth,
                );
                final itemWidth =
                    (constraints.maxWidth / columns).floorToDouble();
                return ChangeNotifierProvider<SubQuestionWrapper>.value(
                  value: group,
                  child: Consumer<SubQuestionWrapper>(
                    builder: (context, group, _) {
                      final options = group.subQuestion.options;
                      final selected =
                          options.firstWhereOrNull((option) => option.selected);
                      return Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          for (final (index, asset) in const [
                            AppAsset.firstPainReview,
                            AppAsset.secondPainReview,
                            AppAsset.thirdPainReview,
                            AppAsset.forthPainReview,
                            AppAsset.fifthPainReview,
                            AppAsset.sixthPainReview,
                          ].indexed)
                            SizedBox(
                              width: itemWidth,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Image.asset(asset,
                                        height: mobile ? 40 : 48.h),
                                    customHeight(mobile || isSpeechTherapyPain
                                        ? 10
                                        : 10.h),
                                    Text(
                                      options[index].label,
                                      textAlign: TextAlign.center,
                                      style: labelStyle,
                                    ),
                                    customHeight(mobile
                                        ? 10
                                        : (isSpeechTherapyPain ? 4 : 10.h)),
                                    AppRadioButton(
                                      value: options[index].value,
                                      groupValue: selected?.value,
                                      onChanged: (value) {
                                        for (final option in options) {
                                          option.selected =
                                              value == option.value;
                                        }
                                        group.forceNotify();
                                      },
                                    ),
                                    customHeight(mobile
                                        ? 14
                                        : (isSpeechTherapyPain ? 6 : 14.h)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
            Html(
                data:
                    '<i>${que.subQuestionWrappers[1].subQuestion.description}</i>')
          ],
        );
      }),
    );
  }

  double _minItemWidth(
    BuildContext context,
    Iterable<String> labels,
    TextStyle style,
  ) {
    const horizontalPadding = 8.0;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var width = 90.0;
    for (final label in labels) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      final labelWidth = painter.width.ceilToDouble() + horizontalPadding;
      if (labelWidth > width) width = labelWidth;
    }
    painter.dispose();
    return width;
  }
}
