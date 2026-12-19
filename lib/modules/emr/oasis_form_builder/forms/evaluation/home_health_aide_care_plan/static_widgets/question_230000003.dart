import 'package:flutter/material.dart';

import 'care_plan_task_table.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/static_decoration.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question230000003 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  Question230000003({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return CarePlanTaskTable(
      child: Column(
        spacing: CarePlanTaskTable.rowGap,
        children: [
          CarePlanTaskTable.heading(),
          for (final group in questionWrapper.subQuestionWrappers) ...[
            if (group.subQuestion.id == 1)
              _getDataRowIndex0(group)
            else
              _getDataRow(group),
            const Divider(height: 8, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _getDataRowIndex0(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          final options = subQuestionWrapper.subQuestion.options;
          return Container(
            child: Row(
              spacing: CarePlanTaskTable.columnGap,
              children: [
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[0],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TitleDescription(
                        title: subQuestionWrapper.subQuestion.title,
                        textAlign: 'left',
                      ),
                      _getCheckBox(subQuestionWrapper, 3),
                      _getCheckBox(subQuestionWrapper, 4),
                      _getCheckBox(subQuestionWrapper, 5),
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: _getRadio(
                            subQuestionWrapper, 6, options.sublist(6)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: _getRadio(
                            subQuestionWrapper, 7, options.sublist(6)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[1],
                  child: Center(child: _getCheckBox(subQuestionWrapper, 0)),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[2],
                  child: _getTextField(subQuestionWrapper, 1),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[3],
                  child: _getTextField(subQuestionWrapper, 2),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _getDataRow(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          final options = subQuestionWrapper.subQuestion.options;
          return Container(
            child: Row(
              spacing: CarePlanTaskTable.columnGap,
              children: [
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[0],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TitleDescription(
                        title: subQuestionWrapper.subQuestion.title,
                        textAlign: 'left',
                      ),
                      if (options.length > 3)
                        ...options.sublist(3).map(
                              (option) => _getCheckBox(
                                  subQuestionWrapper, option.index),
                            ),
                    ],
                  ),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[1],
                  child: Center(child: _getCheckBox(subQuestionWrapper, 0)),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[2],
                  child: _getTextField(subQuestionWrapper, 1),
                ),
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[3],
                  child: _getTextField(subQuestionWrapper, 2),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _getCheckBox(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      {bool isEnabled = true}) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
      isEnabled: isEnabled,
    );
  }

  Widget _getRadio(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      List<StaticOptionModel> options,
      {bool isEnabled = true}) {
    final option = subQuestionWrapper.subQuestion.options[optionIndex];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 24,
          width: 24,
          child: Radio(
            value: option.value,
            groupValue:
                options.firstWhereOrNull((option) => option.selected)?.value,
            activeColor: AppColors.textGreyColor,
            fillColor: const WidgetStatePropertyAll(AppColors.textGreyColor),
            onChanged: (value) {
              if (optionIndex == 8) {
                subQuestionWrapper.subQuestion.options[optionIndex].selected =
                    true;
                subQuestionWrapper
                    .subQuestion.options[optionIndex + 1].selected = false;
              } else {
                subQuestionWrapper.subQuestion.options[optionIndex].selected =
                    true;
                subQuestionWrapper
                    .subQuestion.options[optionIndex - 1].selected = false;
              }
              subQuestionWrapper.updateTextFieldValue(
                  optionIndex, option.value);
              subQuestionWrapper.forceNotify();
            },
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Html(
            data: option.label,
            shrinkWrap: true,
            style: FormBuilderTextStyle.enableDisableHtmlStyle(true),
          ),
        ),
        if (option.selected && (option.popupCode ?? '').isNotEmpty)
          Flexible(
            child: Html(
              data: ': <i>${option.value}</i>',
              shrinkWrap: true,
              style: FormBuilderTextStyle.enableDisableHtmlStyle(true),
            ),
          ),
      ],
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      {bool isEnabled = true}) {
    final option = subQuestionWrapper.subQuestion.options[optionIndex];

    return SizedBox(
      width: double.infinity,
      child: StaticTextFieldElement(
        option: option,
        subQuestion: subQuestionWrapper.subQuestion,
        onUpdate: (optionIndex, value) {
          subQuestionWrapper.updateTextFieldValue(optionIndex, value);
        },
        enabled: isEnabled,
      ),
    );
  }
}
