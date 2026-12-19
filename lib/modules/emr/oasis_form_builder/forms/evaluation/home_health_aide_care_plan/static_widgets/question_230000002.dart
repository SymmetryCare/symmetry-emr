import 'package:flutter/material.dart';

import 'care_plan_task_table.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question230000002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  Question230000002({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return CarePlanTaskTable(
      child: Column(
        spacing: CarePlanTaskTable.rowGap,
        children: [
          CarePlanTaskTable.heading(),
          for (final group in questionWrapper.subQuestionWrappers) ...[
            _getDataRow(group),
            const Divider(height: 8, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _getDataRow(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          return Container(
            child: Row(
              spacing: CarePlanTaskTable.columnGap,
              children: [
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[0],
                  child: TitleDescription(
                    title: subQuestionWrapper.subQuestion.title,
                    textAlign: 'left',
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
