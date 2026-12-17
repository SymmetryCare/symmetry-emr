import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question10004003 extends StatelessWidget {
  const Question10004003({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;
  @override
  Widget build(BuildContext context) {
    if (queWrapper.question.id == 10004003) {
      return _buildRnFields();
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 10.h,
      children: [
        SizedBox(
          width: Responsive.isMobile(context)
              ? MediaQuery.sizeOf(context).width - 50
              : 250.w,
          child: StaticDateFieldWidget(
              subQuestionWrapper: queWrapper.subQuestionWrappers[0]),
        ),
        customWidth(20.w),
        SizedBox(
          width: Responsive.isMobile(context)
              ? MediaQuery.sizeOf(context).width - 50
              : 250.w,
          child: StaticTextFieldWidget(
              subQuestionWrapper: queWrapper.subQuestionWrappers[1]),
        )
      ],
    );
  }

  Widget _buildRnFields() {
    final date = queWrapper.subQuestionWrappers[0];
    final reason = queWrapper.subQuestionWrappers[1];
    final dateField = ListenableBuilder(
      listenable: date,
      builder: (context, _) {
        final option = date.subQuestion.options.first;
        return StaticDateFieldElement(
          initialDate: DateTime.tryParse(option.value),
          onDateChange: (value) =>
              date.updateTextFieldValue(option.index, value.toIso8601String()),
        );
      },
    );
    final reasonField = ListenableBuilder(
      listenable: reason,
      builder: (context, _) => StaticTextFieldElement(
        option: reason.subQuestion.options.first,
        subQuestion: reason.subQuestion,
        onUpdate: reason.updateTextFieldValue,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 380) {
                return Column(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [dateField, reasonField],
                );
              }
              return Row(
                spacing: 40,
                children: [
                  Expanded(child: dateField),
                  Expanded(child: reasonField),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
