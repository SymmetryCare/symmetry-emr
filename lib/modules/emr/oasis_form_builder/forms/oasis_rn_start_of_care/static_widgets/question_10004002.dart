import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10004002 extends StatelessWidget {
  const Question10004002({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    final date = queWrapper.subQuestionWrappers[0];
    final unknown = ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: queWrapper.subQuestionWrappers[1],
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, _) => SubQuestionCheckbox(
          subQuestionWrapper: wrapper,
          optionIndex: 0,
          isEnabled: true,
        ),
      ),
    );
    if (queWrapper.question.id == 10004002) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 30,
        runSpacing: 8,
        children: [
          SizedBox(
            width: 270,
            child: ListenableBuilder(
              listenable: date,
              builder: (context, _) {
                final option = date.subQuestion.options.first;
                return StaticDateFieldElement(
                  initialDate: DateTime.tryParse(option.value),
                  onDateChange: (value) => date.updateTextFieldValue(
                      option.index, value.toIso8601String()),
                );
              },
            ),
          ),
          unknown,
        ],
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 10.h,
      children: [
        SizedBox(
          width: 250.w,
          child: StaticDateFieldWidget(subQuestionWrapper: date),
        ),
        customWidth(20.w),
        unknown,
      ],
    );
  }
}
