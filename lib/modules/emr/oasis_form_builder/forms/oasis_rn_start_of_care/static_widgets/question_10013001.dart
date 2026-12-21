import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_info_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question10013001 extends StatelessWidget {
  const Question10013001({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        return Column(
          children: [
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(),
                      _getSymptomPresenceNotice(),
                      const Divider(),
                      _getSymptomFrequencyNotice(),
                      const Divider(),
                    ],
                  )
                : Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 20.w, vertical: 25.h),
                    decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.iconGrey,
                        ),
                        borderRadius: BorderRadius.circular(4.r)),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 6,
                            child: Row(
                              children: [
                                Expanded(
                                  child: _getSymptomPresenceNotice(),
                                ),
                                Expanded(
                                  child: _getSymptomFrequencyNotice(),
                                )
                              ],
                            )),
                        Expanded(
                            flex: 4,
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                        child: Html(
                                      data:
                                          '<div style="text-align:center"><b>1. Symptom Presence</b></div>',
                                      style: FormBuilderTextStyle.htmlTextStyle(
                                          false),
                                    )),
                                    Expanded(
                                        child: Html(
                                      data:
                                          '<div style="text-align:center"><b>2. Symptom Frequency</b></div>',
                                      style: FormBuilderTextStyle.htmlTextStyle(
                                          false),
                                    )),
                                  ],
                                ),
                                Html(
                                  data:
                                      '''<div style="text-align: center; font-weight: bold;">↓ Enter Scores in ↓<br> Boxes </div>''',
                                  shrinkWrap: true,
                                  style:
                                      FormBuilderTextStyle.htmlTextStyle(false),
                                )
                              ],
                            ))
                      ],
                    ),
                  ),
            LayoutBuilder(
              builder: (context, constraints) => _buildInterviewRows(
                que.subQuestionWrappers,
                isMobile,
                useDischargeLayout: que.question.id == 140425001 &&
                    !isMobile &&
                    constraints.maxWidth >= 900,
              ),
            ),
            StaticInfoWidget(
                subQuestion: que.subQuestionWrappers[30].subQuestion)
          ],
        );
      }),
    );
  }

  Widget _buildInterviewRows(
    List<SubQuestionWrapper> questions,
    bool isMobile, {
    required bool useDischargeLayout,
  }) {
    return ListView.separated(
      itemCount: 10,
      shrinkWrap: true,
      separatorBuilder: (context, index) => Divider(
        height: useDischargeLayout ? 1 : null,
        color: AppColors.iconGrey,
      ),
      itemBuilder: (context, index) {
        final question = questions[index];
        if (index == 2) {
          final style = FormBuilderTextStyle.htmlTextStyle(false);
          if (useDischargeLayout) style['body']!.margin = Margins.zero;
          final instruction = Html(
            data: question.subQuestion.title,
            style: style,
          );
          return useDischargeLayout
              ? ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: instruction,
                  ),
                )
              : instruction;
        }

        final label = _getLabelWidget(question);
        final fields = _getDataWidget(
          questions[index + 10],
          questions[index + 20],
          isMobile,
          spacing: useDischargeLayout ? 34 : 30,
        );
        if (isMobile) return Column(children: [label, fields]);

        final row = Row(
          children: [
            Expanded(
              flex: useDischargeLayout ? 66 : 6,
              child: useDischargeLayout
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 654),
                          child: label,
                        ),
                      ),
                    )
                  : label,
            ),
            Expanded(
              flex: useDischargeLayout ? 34 : 4,
              child: useDischargeLayout
                  ? Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: fields,
                    )
                  : fields,
            ),
          ],
        );
        return useDischargeLayout
            ? ConstrainedBox(
                constraints: BoxConstraints(minHeight: index == 9 ? 68 : 79),
                child: row,
              )
            : row;
      },
    );
  }

  Widget _getDataWidget(
    SubQuestionWrapper subQuestionWrapper1,
    SubQuestionWrapper subQuestionWrapper2,
    bool isMobile, {
    required double spacing,
  }) {
    return Row(
      spacing: spacing,
      children: [
        Expanded(
          child: Column(
            children: [
              if (isMobile)
                Html(
                  data: 'Symptom Presence',
                  style: FormBuilderTextStyle.htmlTextStyle(false),
                ),
              StaticDropdownWidget(
                subQuestionWrapper: subQuestionWrapper1,
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              if (isMobile)
                Html(
                  data: 'Symptom Frequency',
                  style: FormBuilderTextStyle.htmlTextStyle(false),
                ),
              StaticDropdownWidget(
                subQuestionWrapper: subQuestionWrapper2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _getLabelWidget(SubQuestionWrapper subQuestionWrapper) {
    return Html(
      data: subQuestionWrapper.subQuestion.title,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  Widget _getSymptomPresenceNotice() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Html(
          data: '<b>1. Symptom Presence</b>',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '0. <b>No</b> (enter 0 in column 2)',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '1. <b>Yes</b> (enter 0-3 in column 2)',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '9. <b>No response</b> leave column 2 blank',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '- Not Assessed / No Information',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
      ],
    );
  }

  Widget _getSymptomFrequencyNotice() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Html(
          data: '<b>2. Symptom Frequency</b>',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '0. <b>Never or 1 day</b>',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '1. <b>2-6 days</b> (several days)',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '2. <b>7-11 days</b> (half or more of the days)',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        Html(
          data: '3. <b>12-14 days</b> (nearly every day)',
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
      ],
    );
  }
}
