import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_option_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';

class Question10003007 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question10003007({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (BuildContext context, questionWrapper, Widget? child) {
          final subQuestion1 =
              questionWrapper.subQuestionWrappers[0].subQuestion;
          final subQue1Option = subQuestion1.options.first;
          final subQuestion2 =
              questionWrapper.subQuestionWrappers[1].subQuestion;
          final subQue2Option = subQuestion2.options.first;
          final isRnStartOfCare = questionWrapper.question.id == 10003007;
          final dateField = StaticDateFieldElement(
            onDateChange: (newDate) {
              questionWrapper.subQuestionWrappers[0].updateTextFieldValue(
                  subQue1Option.index, newDate.toIso8601String());
              subQue2Option.selected = false;
              questionWrapper.subQuestionWrappers[1].forceNotify();
              questionWrapper.forceNotify();
            },
            initialDate: DateTime.tryParse(subQue1Option.value),
          );
          final instruction = Text(
            "   →Go to M0110 , if date entered",
            style: FormBuilderTextStyle.normal10style
                .copyWith(fontStyle: FontStyle.italic),
            textAlign: TextAlign.left,
          );
          return Column(
            children: [
              if (isRnStartOfCare)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 340) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: [instruction, dateField],
                        );
                      }
                      return Row(
                        spacing: 12,
                        children: [
                          Expanded(child: instruction),
                          Expanded(child: dateField),
                        ],
                      );
                    },
                  ),
                )
              else if (Responsive.isMobile(context))
                Column(
                  children: [
                    dateField,
                    Align(
                      alignment: Alignment.bottomRight,
                      child: instruction,
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    sbw(2),
                    Expanded(child: dateField),
                    Expanded(child: instruction),
                  ],
                ),
              Padding(
                padding: EdgeInsets.only(top: isRnStartOfCare ? 12 : 8),
                child: Row(
                  children: [
                    Expanded(
                      child: DynamicOptionElement(
                        label: subQue2Option.label,
                        value: subQue2Option.label,
                        selected: subQue2Option.selected,
                        optionsAlignment: isRnStartOfCare
                            ? OptionsAlignment.vertical
                            : OptionsAlignment.horizontal,
                        onTap: (_, __) {
                          questionWrapper.subQuestionWrappers[0]
                              .clearTextFieldAt(subQue1Option.index);
                          questionWrapper.subQuestionWrappers[1]
                              .toggleOption(subQue2Option.index);
                          questionWrapper.forceNotify();
                        },
                        index: subQue2Option.index,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
