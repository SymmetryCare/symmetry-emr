import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question681118001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question681118001({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    final nameGroup = subQuestionWrappers[0];
    final name = StaticTextFieldWidget(subQuestionWrapper: nameGroup);
    final witnessGroup = subQuestionWrappers[3];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListenableBuilder(
          listenable: nameGroup,
          builder: (context, _) => Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              SizedBox(
                width: 112,
                child: name.getTitleWidget(context, nameGroup.subQuestion),
              ),
              SizedBox(
                width: 435,
                child: name.getOptionsWidgets(context, nameGroup).single,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        StaticCheckBoxWidget(
          subQuestionWrapper: subQuestionWrappers[1],
          labelSpacing: 18,
        ),
        ChangeNotifierProvider.value(
          value: subQuestionWrappers[2],
          child: Consumer<SubQuestionWrapper>(
            builder: (BuildContext context,
                SubQuestionWrapper subQuestionWrapper, Widget? child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaticCheckBoxWidget(
                    subQuestionWrapper: subQuestionWrapper,
                    labelSpacing: 18,
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(54, 4, 0, 4),
                    child: ListenableBuilder(
                      listenable: witnessGroup,
                      builder: (context, _) => Wrap(
                        runSpacing: 4,
                        children: [
                          for (final option in witnessGroup.subQuestion.options)
                            SizedBox(
                              width: 230,
                              child: StaticRadioElement(
                                subQueWrapper: witnessGroup,
                                optionIndex: option.index,
                                compact: true,
                                tightLabel: true,
                                enabled: subQuestionWrapper
                                    .subQuestion.options.first.selected,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        StaticCheckBoxWidget(
          subQuestionWrapper: subQuestionWrappers[4],
          labelSpacing: 18,
        ),
      ],
    );
  }
}
