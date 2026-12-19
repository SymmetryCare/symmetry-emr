import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question340598002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question340598002({super.key, required this.questionWrapper});

  bool get _isCarePlan => questionWrapper.question.id == 230514002;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    if (_isCarePlan) {
      return ListenableBuilder(
        listenable: questionWrapper,
        builder: (context, _) => _buildCarePlan(context, subQuestionWrappers),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        StaticCheckBoxWidget(subQuestionWrapper: subQuestionWrappers[0]),
        _getRow1(subQuestionWrappers[1]),
        _getRow2(subQuestionWrappers[2], isMobile),
        _getRow3(subQuestionWrappers[3], isMobile),
        _getRow4(subQuestionWrappers[4], isMobile),
        StaticCheckBoxWidget(subQuestionWrapper: subQuestionWrappers[5]),
      ],
    );
  }

  Widget _buildCarePlan(BuildContext context, List<SubQuestionWrapper> groups) {
    final heading = StaticCheckBoxWidget(subQuestionWrapper: groups[0]);

    Widget line(List<Widget> children, {double spacing = 4}) => Wrap(
          spacing: spacing,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        );

    bool selected(int group) => groups[group].subQuestion.options.first.selected;
    Widget leadingCheckbox(int group) => _getCheckBox(
          groups[group],
          0,
          labelSpacing: 24,
        );

    Widget field(int group, int option, double width) => SizedBox(
          width: width,
          child: _getTextField(groups[group], option, isEnabled: selected(group)),
        );

    Widget label(String text, int group) => Html(
          data: text,
          shrinkWrap: true,
          style: FormBuilderTextStyle.enableDisableHtmlStyle(selected(group)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        line([
          heading.getTitleWidget(context, groups[0].subQuestion),
          ...heading.getWidget(context, subQuestionWrapper: groups[0]),
        ], spacing: 22),
        line([
          SizedBox(width: 136, child: leadingCheckbox(1)),
          line([field(1, 1, 104), label('days', 1)]),
        ]),
        line([
          SizedBox(width: 136, child: leadingCheckbox(2)),
          field(2, 1, 326),
        ]),
        line([
          SizedBox(width: 194, child: leadingCheckbox(3)),
          _getCheckBox(groups[3], 1, isEnabled: selected(3)),
          _getCheckBox(groups[3], 2, isEnabled: selected(3)),
        ]),
        line([
          SizedBox(width: 136, child: leadingCheckbox(4)),
          _getCheckBox(groups[4], 1, isEnabled: selected(4)),
          _getCheckBox(groups[4], 2, isEnabled: selected(4)),
          line([
            label('Of', 4),
            field(4, 3, 98),
            label('lb. Over', 4),
          ], spacing: 0),
          line([field(4, 4, 98), label('(Time Period)', 4)], spacing: 0),
        ], spacing: 0),
        StaticCheckBoxWidget(subQuestionWrapper: groups[5], labelSpacing: 24),
      ],
    );
  }

  Widget _getRow1(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          return Row(
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              SizedBox(
                width: 120.w,
                child: _getTextField(subQuestionWrapper, 1,
                    isEnabled:
                        subQuestionWrapper.subQuestion.options.first.selected),
              ),
              Html(
                data: 'days',
                shrinkWrap: true,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(
                    subQuestionWrapper.subQuestion.options.first.selected),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _getRow2(SubQuestionWrapper subQuestionWrapper, bool isMobile) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          return isMobile?Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              _getTextField(subQuestionWrapper, 1,
                  isEnabled: subQuestionWrapper
                      .subQuestion.options.first.selected),
            ],
          ):Row(
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: 100.w),
                  child: _getTextField(subQuestionWrapper, 1,
                      isEnabled: subQuestionWrapper
                          .subQuestion.options.first.selected),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _getRow3(SubQuestionWrapper subQuestionWrapper, bool isMobile) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          return isMobile?Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              Padding(
                padding: const EdgeInsets.only(left: 35.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _getCheckBox(subQuestionWrapper, 1,
                        isEnabled:
                        subQuestionWrapper.subQuestion.options.first.selected),
                    _getCheckBox(subQuestionWrapper, 2,
                        isEnabled:
                        subQuestionWrapper.subQuestion.options.first.selected),
                  ],
                ),
              )
            ],
          ):Row(
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              _getCheckBox(subQuestionWrapper, 1,
                  isEnabled:
                      subQuestionWrapper.subQuestion.options.first.selected),
              _getCheckBox(subQuestionWrapper, 2,
                  isEnabled:
                      subQuestionWrapper.subQuestion.options.first.selected),
            ],
          );
        },
      ),
    );
  }

  Widget _getRow4(SubQuestionWrapper subQuestionWrapper, bool isMobile) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          final enabled = subQuestionWrapper.subQuestion.options.first.selected;
          return isMobile?Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              Padding(
                padding: const EdgeInsets.only(left: 35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _getCheckBox(subQuestionWrapper, 1, isEnabled: enabled),
                    Wrap(
                      children: [
                        _getCheckBox(subQuestionWrapper, 2, isEnabled: enabled),
                        Html(
                          data: 'Of',
                          shrinkWrap: true,
                          style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
                        ),
                        SizedBox(
                          width: 80.w,
                          child: _getTextField(subQuestionWrapper, 3, isEnabled: enabled),
                        ),
                        Html(
                          data: 'lb. Over',
                          shrinkWrap: true,
                          style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
                        ),
                        SizedBox(
                          width: 80.w,
                          child: _getTextField(subQuestionWrapper, 4, isEnabled: enabled),
                        ),
                        Html(
                          data: '(Time Period)',
                          shrinkWrap: true,
                          style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            ],
          ):Wrap(
            children: [
              _getCheckBox(subQuestionWrapper, 0),
              _getCheckBox(subQuestionWrapper, 1, isEnabled: enabled),
              _getCheckBox(subQuestionWrapper, 2, isEnabled: enabled),
              Html(
                data: 'Of',
                shrinkWrap: true,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
              ),
              SizedBox(
                width: 80.w,
                child: _getTextField(subQuestionWrapper, 3, isEnabled: enabled),
              ),
              Html(
                data: 'lb. Over',
                shrinkWrap: true,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
              ),
              SizedBox(
                width: 80.w,
                child: _getTextField(subQuestionWrapper, 4, isEnabled: enabled),
              ),
              Html(
                data: '(Time Period)',
                shrinkWrap: true,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _getCheckBox(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      {bool isEnabled = true, double labelSpacing = 4}) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
      isEnabled: isEnabled,
      labelSpacing: labelSpacing,
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      {bool isEnabled = true}) {
    final option = subQuestionWrapper.subQuestion.options[optionIndex];

    return StaticTextFieldElement(
      option: option,
      subQuestion: subQuestionWrapper.subQuestion,
      onUpdate: (optionIndex, value) {
        subQuestionWrapper.updateTextFieldValue(optionIndex, value);
      },
      enabled: isEnabled,
      singleLine: _isCarePlan,
    );
  }
}
