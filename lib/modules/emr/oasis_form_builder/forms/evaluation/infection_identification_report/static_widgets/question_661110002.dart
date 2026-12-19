import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';

class Question661110002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question661110002({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    return Column(
      spacing: 14,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChangeNotifierProvider<SubQuestionWrapper>.value(
          value: subQuestionWrappers[0],
          child: Consumer<SubQuestionWrapper>(
              builder: (context, subQuestionWrapper, ch) {
            final isEnabled =
                subQuestionWrapper.subQuestion.options.first.selected;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListenableBuilder(
                  listenable: subQuestionWrappers[1],
                  builder: (context, _) {
                    final checkbox = StaticCheckBoxWidget(
                      subQuestionWrapper: subQuestionWrappers[1],
                      enabled: isEnabled,
                    );
                    return Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _getRadio(subQuestionWrapper, 0),
                        ...checkbox.getWidget(context,
                            subQuestionWrapper: subQuestionWrappers[1]),
                      ],
                    );
                  },
                ),
                _dateRow(subQuestionWrappers[2], isEnabled, labelWidth: 184)
              ],
            );
          }),
        ),
        ChangeNotifierProvider<SubQuestionWrapper>.value(
          value: subQuestionWrappers[0],
          child: Consumer<SubQuestionWrapper>(
              builder: (context, subQuestionWrapper, ch) {
            final isEnabled =
                subQuestionWrapper.subQuestion.options.last.selected;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _getRadio(subQuestionWrapper, 1),
                _dateRow(subQuestionWrappers[3], isEnabled, labelWidth: 236)
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _dateRow(SubQuestionWrapper group, bool enabled,
      {required double labelWidth}) {
    final date = StaticDateFieldWidget(
      subQuestionWrapper: group,
      enabled: enabled,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 58, top: 8),
      child: ListenableBuilder(
        listenable: group,
        builder: (context, _) => Wrap(
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: labelWidth,
              child: date.getTitleWidget(context, group.subQuestion),
            ),
            SizedBox(
              width: 166,
              child: date.getOptionsWidgets(context, group, false).single,
            ),
          ],
        ),
      ),
    );
  }

  Widget _getRadio(SubQuestionWrapper subQuestionWrapper, int optionIndex) {
    return StaticRadioElement(
      subQueWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
      compact: true,
    );
  }
}
