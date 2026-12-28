import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart' show Responsive;

class Question510891006 extends StatelessWidget {
  const Question510891006({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (const {470759006, 550997007}.contains(que.question.id)) {
          final field =
              StaticTextFieldWidget(subQuestionWrapper: que.subQuestionWrappers[0]);
          final notApplicable = StaticCheckBoxWidget(
            subQuestionWrapper: que.subQuestionWrappers[1],
          );
          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 335) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [field, notApplicable],
                );
              }
              return Row(
                spacing: 12,
                children: [
                  Expanded(child: field),
                  SizedBox(width: 72, child: notApplicable),
                ],
              );
            },
          );
        }
        return Column(
          children: [
           if(!isMobile) Row(
              children: [
                Expanded(
                  child: StaticTextFieldWidget(
                    subQuestionWrapper: que.subQuestionWrappers[0],
                  ),
                ),
                Expanded(
                  child: StaticCheckBoxWidget(
                    subQuestionWrapper: que.subQuestionWrappers[1],
                  ),
                )
              ],
           ),
            if(isMobile)Column(
              children: [
                StaticTextFieldWidget(
                  subQuestionWrapper: que.subQuestionWrappers[0],
                ),
                StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[1],
                ),
              ],
            )
          ],
        );
      }),
    );
  }
}
