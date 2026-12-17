import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

class Question10006006 extends StatelessWidget {
  const Question10006006({super.key, required this.questionWrapper});
  final QuestionWrapper questionWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        if (que.question.id == 10006006) {
          return _buildRnCaregiver(que);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[0]),
            customHeight(28.h),
            StaticTextFieldWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[1]),
            StaticTextFieldWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[2]),
          ],
        );
      }),
    );
  }

  Widget _buildRnCaregiver(QuestionWrapper wrapper) {
    final questions = wrapper.subQuestionWrappers;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChangeNotifierProvider.value(
            value: questions[0],
            child: Consumer<SubQuestionWrapper>(
              builder: (context, options, _) {
                final checkboxes = StaticCheckBoxWidget(
                  subQuestionWrapper: options,
                ).getWidget(context, subQuestionWrapper: options);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final threeColumns = constraints.maxWidth >= 460;
                    return Table(
                      columnWidths: threeColumns
                          ? const {
                              0: FlexColumnWidth(7),
                              1: FlexColumnWidth(8),
                              2: FlexColumnWidth(4),
                            }
                          : const {},
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      children: threeColumns
                          ? [
                              TableRow(children: [
                                checkboxes[0],
                                checkboxes[1],
                                const SizedBox.shrink(),
                              ]),
                              TableRow(children: [
                                checkboxes[3],
                                checkboxes[4],
                                checkboxes[2],
                              ]),
                              TableRow(children: [
                                checkboxes[5],
                                const SizedBox.shrink(),
                                const SizedBox.shrink(),
                              ]),
                            ]
                          : [
                              TableRow(
                                  children: [checkboxes[0], checkboxes[1]]),
                              TableRow(
                                  children: [checkboxes[3], checkboxes[4]]),
                              TableRow(
                                  children: [checkboxes[2], checkboxes[5]]),
                            ],
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          StaticTextFieldWidget(
            subQuestionWrapper: questions[1],
            titleFlex: 1,
            valueFlex: 1,
          ),
          const SizedBox(height: 8),
          StaticTextFieldWidget(
            subQuestionWrapper: questions[2],
            titleFlex: 1,
            valueFlex: 1,
          ),
        ],
      ),
    );
  }
}
