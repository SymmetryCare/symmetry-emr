import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

class Question340598001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question340598001({super.key, required this.questionWrapper});

  bool get _isCarePlan => questionWrapper.question.id == 230514001;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    return Column(
      spacing: _isCarePlan ? 5 : 15,
      crossAxisAlignment:
          _isCarePlan ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        StaticCheckBoxWidget(
          subQuestionWrapper: subQuestionWrappers[0],
          labelSpacing: _isCarePlan ? 24 : 4,
        ),
        _getRow(subQuestionWrappers[1], isMobile),
        _getRow(subQuestionWrappers[2], isMobile),
        _getRow(subQuestionWrappers[3], isMobile),
        _getRow(subQuestionWrappers[4], isMobile),
        _getRow(subQuestionWrappers[5], isMobile),
        _getRow(subQuestionWrappers[6], isMobile),
        _getRow(subQuestionWrappers[7], isMobile),
      ],
    );
  }

  Widget _getRow(SubQuestionWrapper subQuestionWrapper, bool isMobile) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          final option1 = subQuestionWrapper.subQuestion.options[0];
          final option2 = subQuestionWrapper.subQuestion.options[1];
          final option3 = subQuestionWrapper.subQuestion.options[2];
          final checkbox = SubQuestionCheckbox(
            subQuestionWrapper: subQuestionWrapper,
            optionIndex: option1.index,
            isEnabled: true,
            labelSpacing: _isCarePlan ? 24 : 4,
            onChange: (_) => questionWrapper.forceNotify(),
          );
          if (_isCarePlan || !isMobile) {
            return LayoutBuilder(
              builder: (context, constraints) {
                const labelWidth = 190.0;
                const fieldWidth = 214.0;
                const gap = 10.0;
                final width = constraints.maxWidth;
                final inline = width >= labelWidth + 2 * (fieldWidth + gap);
                final responsiveFieldWidth = width < 260
                    ? width
                    : ((width - gap) / 2).clamp(0.0, fieldWidth).toDouble();
                return Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: gap,
                  runSpacing: 4,
                  children: [
                    SizedBox(
                      width: inline ? labelWidth : width,
                      child: checkbox,
                    ),
                    for (final option in [option2, option3])
                      SizedBox(
                        width: inline ? fieldWidth : responsiveFieldWidth,
                        child: _getTextField(
                            subQuestionWrapper, option, option1.selected, false),
                      ),
                  ],
                );
              },
            );
          }
          return Column(
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: checkbox,
                  ),
                  if (!isMobile)
                    Expanded(
                      child: _getTextField(subQuestionWrapper, option2,
                          option1.selected, isMobile),
                    ),
                  if (!isMobile)
                    Expanded(
                        child: _getTextField(subQuestionWrapper, option3,
                            option1.selected, isMobile)),
                ],
              ),
              if (isMobile)
                Row(
                  spacing: 10,
                  children: [

                    Expanded(
                      child: _getTextField(
                          subQuestionWrapper, option2, option1.selected, isMobile),
                    ),

                    Expanded(
                      child: _getTextField(
                          subQuestionWrapper, option3, option1.selected, isMobile),
                    ),
                  ],
                )
            ],
          );
        },
      ),
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper,
      StaticOptionModel option, bool isEnabled, bool isMobile) {
    return isMobile
        ? Column(
      crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Html(
                data: option.label,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(isEnabled),
                shrinkWrap: true,
              ),
              StaticTextFieldElement(
                option: option,
                subQuestion: subQuestionWrapper.subQuestion,
                onUpdate: (optionIndex, newValue) {
                  subQuestionWrapper.updateTextFieldValue(
                      optionIndex, newValue);
                },
                enabled: isEnabled,
              ),
            ],
          )
        : Row(
            spacing: _isCarePlan ? 4 : 10.w,
            children: [
              Html(
                data: option.label,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(isEnabled),
                shrinkWrap: true,
              ),
              Expanded(
                child: StaticTextFieldElement(
                  option: option,
                  subQuestion: subQuestionWrapper.subQuestion,
                  onUpdate: (optionIndex, newValue) {
                    subQuestionWrapper.updateTextFieldValue(
                        optionIndex, newValue);
                  },
                  enabled: isEnabled,
                  singleLine: _isCarePlan,
                ),
              ),
            ],
          );
  }
}
