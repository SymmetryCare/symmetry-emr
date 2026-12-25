import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question10008003 extends StatelessWidget {
  const Question10008003({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  static const _height =
      'Height (in inches). Record most recent height measure since the most recent SOC/ROC .';
  static const _weight =
      'Weight (in pounds). Base weight on most recent measure in last 30 days; measure weight consistently, according to standard agency practice (forexample, ina.m. after voiding, before meal, with shoes off, etc.) ';

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        if (!isMobile || que.question.id == 10008003) {
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                _measurement(
                    que.subQuestionWrappers[0], 'a. - $_height', 'inches'),
                _measurement(
                    que.subQuestionWrappers[1], 'b. - $_weight', 'pounds'),
              ],
            ),
          );
        }
        return isMobile
            ? Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 100.w,
                        child: StaticTextFieldWidget(
                            subQuestionWrapper: que.subQuestionWrappers[0]),
                      ),
                      sbw(10),
                      Text(
                        "inches",
                        style: FormBuilderTextStyle.normal10style,
                      ),
                    ],
                  ),
                  sbh(10),
                  Text(
                    'a. - $_height',
                    style: FormBuilderTextStyle.normal10style,
                  ),
                  sbh(20),
                  Row(
                    children: [
                      SizedBox(
                        width: 100.w,
                        child: StaticTextFieldWidget(
                            subQuestionWrapper: que.subQuestionWrappers[1]),
                      ),
                      sbw(10),
                      Text(
                        "pounds",
                        style: FormBuilderTextStyle.normal10style,
                      ),
                    ],
                  ),
                  sbh(10),
                  Text(
                    'b. - $_weight',
                    style: FormBuilderTextStyle.normal10style,
                  ),
                ],
              )
            : Column(
                children: [
                  customHeight(18.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          SizedBox(
                              width: 70.w,
                              child: StaticTextFieldWidget(
                                  subQuestionWrapper:
                                      que.subQuestionWrappers[0])),
                          Text(
                            "inches",
                            style: FormBuilderTextStyle.normal10style,
                          ),
                        ],
                      ),
                      customWidth(13.w),
                      Text(
                        "a. -",
                        style: FormBuilderTextStyle.normal10style,
                      ),
                      customWidth(14.w),
                      Flexible(
                        child: Text(
                          _height,
                          style: FormBuilderTextStyle.normal10style,
                        ),
                      ),
                    ],
                  ),
                  customHeight(16.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          SizedBox(
                              width: 70.w,
                              child: StaticTextFieldWidget(
                                  subQuestionWrapper:
                                      que.subQuestionWrappers[1])),
                          Text(
                            "pounds",
                            style: FormBuilderTextStyle.normal10style,
                          ),
                        ],
                      ),
                      customWidth(13.w),
                      Text(
                        "b. -",
                        style: FormBuilderTextStyle.normal10style,
                      ),
                      customWidth(14.w),
                      Flexible(
                        child: Text(
                          _weight,
                          style: FormBuilderTextStyle.normal10style,
                        ),
                      ),
                    ],
                  ),
                ],
              );
      }),
    );
  }

  Widget _measurement(
    SubQuestionWrapper wrapper,
    String description,
    String unit,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(description, style: FormBuilderTextStyle.normal10style),
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: SizedBox(
                width: 140,
                child: ChangeNotifierProvider.value(
                  value: wrapper,
                  child: Consumer<SubQuestionWrapper>(
                    builder: (context, measurement, _) =>
                        StaticTextFieldElement(
                      option: measurement.subQuestion.options.first,
                      subQuestion: measurement.subQuestion,
                      onUpdate: measurement.updateTextFieldValue,
                    ),
                  ),
                ),
              ),
            ),
            Text(unit, style: FormBuilderTextStyle.normal10style),
          ],
        ),
      ],
    );
  }
}
