import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_asset.dart';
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
            Responsive.isMobile(context)
                ? GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    children: List.generate(
                      6,
                      (index) {
                        return ChangeNotifierProvider<SubQuestionWrapper>.value(
                          value: que.subQuestionWrappers[0],
                          child: Consumer<SubQuestionWrapper>(
                            builder: (context, value, child) {
                              final subQuestion = value.subQuestion;
                              var groupValue = subQuestion.options
                                  .firstWhereOrNull((option) => option.selected)
                                  ?.value;

                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    [
                                      AppAsset.firstPainReview,
                                      AppAsset.secondPainReview,
                                      AppAsset.thirdPainReview,
                                      AppAsset.forthPainReview,
                                      AppAsset.fifthPainReview,
                                      AppAsset.sixthPainReview,
                                    ].elementAt(index),
                                    height: 40,
                                  ),
                                  customHeight(10),
                                  Text(
                                    que.subQuestionWrappers[0].subQuestion
                                        .options[index].label,
                                    textAlign: TextAlign.center,
                                    style: FormBuilderTextStyle.normal10style
                                        .copyWith(
                                            fontWeight: FontWeight.w600),
                                  ),
                                  customHeight(10),
                                  AppRadioButton(
                                    value: subQuestion.options[index].value,
                                    groupValue: groupValue,
                                    onChanged: (value) {
                                      groupValue = value ?? "";
                                      for (var i in subQuestion.options) {
                                        i.selected = (value == i.value);
                                      }
                                      que.subQuestionWrappers[0]
                                          .forceNotify();
                                    },
                                  ),
                                  customHeight(14),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.generate(
                      6,
                      (index) {
                        return ChangeNotifierProvider<SubQuestionWrapper>.value(
                          value: que.subQuestionWrappers[0],
                          child: Consumer<SubQuestionWrapper>(
                              builder: (context, value, child) {
                            final subQuestion = value.subQuestion;
                            var groupValue = subQuestion.options
                                .firstWhereOrNull((option) => option.selected)
                                ?.value;
                            final label = Text(
                              subQuestion.options[index].label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _labelStyle,
                            );
                            return Expanded(
                              child: Padding(
                                // Was `14.w` (~66 px a side on desktop with
                                // ScreenUtil's 360 design), which left the
                                // label ~1 letter wide and hid the faces.
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  children: [
                                    Image.asset(
                                      [
                                        AppAsset.firstPainReview,
                                        AppAsset.secondPainReview,
                                        AppAsset.thirdPainReview,
                                        AppAsset.forthPainReview,
                                        AppAsset.fifthPainReview,
                                        AppAsset.sixthPainReview,
                                      ].elementAt(index),
                                      height: 48.h,
                                    ),
                                    customHeight(isSpeechTherapyPain ? 10 : 10.h),
                                    // Two-line slot so the radios line up
                                    // whether or not a label wraps.
                                    SizedBox(
                                      height: _labelStyle.fontSize! * 2.8,
                                      child: isSpeechTherapyPain
                                          ? Center(child: label)
                                          : label,
                                    ),
                                    customHeight(isSpeechTherapyPain ? 4 : 10.h),
                                    AppRadioButton(
                                      value: subQuestion.options[index].value,
                                      groupValue: groupValue,
                                      // activeColor: AppColors.textGreyColor,
                                      // fillColor:
                                      //     const WidgetStatePropertyAll(AppColors.textGreyColor),
                                      onChanged: (value) {
                                        // subQuestionWrapper.toggleOption(static.index);
                                        groupValue = value ?? "";
                                        for (var i in subQuestion.options) {
                                          i.selected = (value == i.value);
                                        }
                                        que.subQuestionWrappers[0]
                                            .forceNotify();
                                        // widget.onChanged?.call(value);
                                        // if (widget.onChanged != null) {
                                        //   widget.onChanged!(value);
                                        // }
                                      },
                                    ),
                                    customHeight(isSpeechTherapyPain ? 6 : 14.h)
                                  ],
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ),
            Html(
                data: "<i>" +
                    que.subQuestionWrappers[1].subQuestion.description +
                    "</i>")
          ],
        );
      }),
    );
  }
}
