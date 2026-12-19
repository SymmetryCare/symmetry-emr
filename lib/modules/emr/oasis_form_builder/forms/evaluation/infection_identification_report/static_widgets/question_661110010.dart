import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question661110010 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question661110010({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final radioGroup = questionWrapper.subQuestionWrappers.first;
    final textGroup = questionWrapper.subQuestionWrappers.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ListenableBuilder(
          listenable: radioGroup,
          builder: (context, _) {
            final radio = StaticRadioWidget(
                subQuestionWrapper: radioGroup, compact: true);
            return Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 272,
                  child: radio.getTitleWidget(context, radioGroup.subQuestion),
                ),
                ...radio.getWidget(context, radioGroup),
              ],
            );
          },
        ),
        Wrap(
          spacing: 94,
          runSpacing: 8,
          children: [
            _getTextField(textGroup, 0, labelWidth: 280),
            _getTextField(textGroup, 1, labelWidth: 88),
          ],
        ),
      ],
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper, int optionIndex,
      {required double labelWidth}) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder:
            (BuildContext context, SubQuestionWrapper value, Widget? child) {
          final question = value.subQuestion;
          final option = question.options[optionIndex];
          return Wrap(
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: labelWidth,
                child: TitleDescription(title: option.label),
              ),
              SizedBox(
                width: 350,
                child: StaticTextFieldElement(
                  option: option,
                  subQuestion: question,
                  onUpdate: value.updateTextFieldValue,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
