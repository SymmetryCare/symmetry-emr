import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10010005 extends StatelessWidget {
  const Question10010005({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final subQuestionWrappers = queWrapper.subQuestionWrappers;
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Selector<QuestionWrapper, bool>(
        builder: (BuildContext context, bool isEnabled, Widget? child) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // StaticCheckBoxWidget(subQuestionWrapper: subQuestion[0]),
              ChangeNotifierProvider<SubQuestionWrapper>.value(
                value: subQuestionWrappers[0],
                child: Consumer<SubQuestionWrapper>(
                    builder: (context, subQue, child) {
                  return _getCheckBox(
                    subQue,
                    subQue.subQuestion.options[0],
                    true,
                    onTap: () {
                      queWrapper.forceNotify();
                    },
                  );
                }),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...List.generate(
                          4,
                          (index) => _visionGroup(
                            subQuestionWrapper: subQuestionWrappers[index + 1],
                            enabled: isEnabled,
                            firstElementWidthMultiplier: 1.5,
                          ),
                        )
                      ],
                    ),
                  ),
                  if (!isMobile)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...List.generate(
                            4,
                            (index) => _visionGroup(
                              subQuestionWrapper:
                                  subQuestionWrappers[index + 5],
                              enabled: isEnabled,
                              firstElementWidthMultiplier: 2,
                            ),
                          )
                        ],
                      ),
                    ),
                ],
              ),
              if (isMobile)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...List.generate(
                      4,
                      (index) => _visionGroup(
                        subQuestionWrapper: subQuestionWrappers[index + 5],
                        enabled: isEnabled,
                        firstElementWidthMultiplier: 1.5,
                      ),
                    )
                  ],
                ),
              StaticCheckBoxWidget(
                subQuestionWrapper: subQuestionWrappers[9],
                enabled: isEnabled,
              ),
            ],
          );
        },
        selector: (BuildContext context, QuestionWrapper questionWrapper) =>
            !questionWrapper
                .subQuestionWrappers.first.subQuestion.options.first.selected,
      ),
    );
  }

  Widget _visionGroup({
    required SubQuestionWrapper subQuestionWrapper,
    required bool enabled,
    required double firstElementWidthMultiplier,
  }) {
    final checkboxes = StaticCheckBoxWidget(
      subQuestionWrapper: subQuestionWrapper,
      enabled: enabled,
      columnCount: 3,
      firstElementWidthMultiplier: firstElementWidthMultiplier,
    );
    if (queWrapper.question.id != 10010005) return checkboxes;

    // Keep the Vision options in a flex row instead of building a Wrap
    // during layout. The narrow R/L cells retain space for their labels.
    return ChangeNotifierProvider.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, _) {
          final options = checkboxes.getWidget(
            context,
            subQuestionWrapper: wrapper,
          );
          if (options.length == 1) return options.single;
          return Row(
            children: [
              for (var index = 0; index < options.length; index++)
                Expanded(flex: index == 0 ? 2 : 1, child: options[index]),
            ],
          );
        },
      ),
    );
  }

  Widget _getCheckBox(SubQuestionWrapper subQuestionWrapper,
      StaticOptionModel option, bool enabled,
      {void Function()? onTap}) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: option.index,
      isEnabled: enabled,
      onChange: (_) {
        onTap?.call();
      },
    );
  }
}
