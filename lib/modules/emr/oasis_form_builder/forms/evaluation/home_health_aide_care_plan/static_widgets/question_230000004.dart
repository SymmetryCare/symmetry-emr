import 'package:flutter/material.dart';

import 'care_plan_task_table.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question230000004 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  Question230000004({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return CarePlanTaskTable(
      child: Column(
        spacing: CarePlanTaskTable.rowGap,
        children: [
          CarePlanTaskTable.heading(),
          for (final group in questionWrapper.subQuestionWrappers) ...[
            switch (group.subQuestion.id) {
              4 => _getDataRow4(group),
              5 => _getDataRow5(group),
              _ => _getDataRow(group),
            },
            const Divider(height: 8, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _getDataRow4(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          //      final options = subQuestionWrapper.subQuestion.options;
          return Container(
            child: Row(
              spacing: CarePlanTaskTable.columnGap,
              children: [
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[0],
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final label = TitleDescription(
                        title: subQuestionWrapper.subQuestion.title,
                        textAlign: 'left',
                      );
                      final field = _getTextField(subQuestionWrapper, 3);
                      if (constraints.maxWidth < 192) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [label, SizedBox(width: 96, child: field)],
                        );
                      }
                      return Row(
                        spacing: 4,
                        children: [
                          Expanded(child: label),
                          SizedBox(width: 96, child: field),
                        ],
                      );
                    },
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

  Widget _getDataRow5(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          //  final options = subQuestionWrapper.subQuestion.options;
          return Container(
            child: Row(
              spacing: CarePlanTaskTable.columnGap,
              children: [
                Expanded(
                  flex: CarePlanTaskTable.columnFlex[0],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const TitleDescription(
                        title: "ROM:",
                        textAlign: 'left',
                      ),
                      _getCheckBox(subQuestionWrapper, 3),
                      _getCheckBox(subQuestionWrapper, 4),
                      const TitleDescription(
                        title: "ROM:",
                        textAlign: 'left',
                      ),
                      _getCheckBox(subQuestionWrapper, 5),
                      _getCheckBox(subQuestionWrapper, 6),
                      const TitleDescription(
                        title: "Leg:",
                        textAlign: 'left',
                      ),
                      _getCheckBox(subQuestionWrapper, 7),
                      _getCheckBox(subQuestionWrapper, 8),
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
                        textAlign: 'left',
                        title: subQuestionWrapper.subQuestion.title,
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
        isEnabled: isEnabled);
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
