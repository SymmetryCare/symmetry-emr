import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question661110005 extends StatelessWidget {
  final QuestionWrapper questionWrapper;
  const Question661110005({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListenableBuilder(
          listenable: subQuestionWrappers[0],
          builder: (context, _) {
            final group = subQuestionWrappers[0];
            final checkbox = StaticCheckBoxWidget(subQuestionWrapper: group);
            return Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 286,
                  child: checkbox.getTitleWidget(context, group.subQuestion),
                ),
                ...checkbox.getWidget(context, subQuestionWrapper: group),
              ],
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: StaticTextFieldWidget(
            subQuestionWrapper: subQuestionWrappers[1],
          ),
        ),
      ],
    );
  }
}
