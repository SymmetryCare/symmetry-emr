import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10015001 extends StatelessWidget {
  const Question10015001({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        final mainOptionSelected =
            que.subQuestionWrappers[0].subQuestion.options.first.selected;
        if (que.question.id == 10015001) {
          return _buildRnHistory(context, que, !mainOptionSelected);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _getCheckBox(que, que.subQuestionWrappers[0], 0, true),
            // StaticCheckBoxWidget(
            //     subQuestionWrapper: que.subQuestionWrappers[0]),
            Responsive.isMobile(context)
                ? Column(
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper: que.subQuestionWrappers[1],
                        enabled: !mainOptionSelected,
                      ),
                      StaticRadioWidget(
                        subQuestionWrapper: que.subQuestionWrappers[2],
                        enabled: !mainOptionSelected,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper: que.subQuestionWrappers[1],
                        enabled: !mainOptionSelected,
                      ),
                      Expanded(
                        child: StaticRadioWidget(
                          subQuestionWrapper: que.subQuestionWrappers[2],
                          enabled: !mainOptionSelected,
                        ),
                      ),
                    ],
                  ),
            Responsive.isMobile(context)
                ? Column(
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper: que.subQuestionWrappers[3],
                        enabled: !mainOptionSelected,
                      ),
                      StaticRadioWidget(
                        subQuestionWrapper: que.subQuestionWrappers[4],
                        enabled: !mainOptionSelected,
                      ),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper: que.subQuestionWrappers[3],
                        enabled: !mainOptionSelected,
                      ),
                      Expanded(
                        child: StaticRadioWidget(
                          subQuestionWrapper: que.subQuestionWrappers[4],
                          enabled: !mainOptionSelected,
                        ),
                      ),
                    ],
                  ),
            StaticCheckBoxWidget(
              subQuestionWrapper: que.subQuestionWrappers[5],
              enabled: !mainOptionSelected,
            ),
            StaticCheckBoxWidget(
              subQuestionWrapper: que.subQuestionWrappers[6],
              enabled: !mainOptionSelected,
            ),
          ],
        );
      }),
    );
  }

  Widget _buildRnHistory(
    BuildContext context,
    QuestionWrapper question,
    bool enabled,
  ) {
    final groups = question.subQuestionWrappers;

    List<Widget> checkboxes(SubQuestionWrapper wrapper) =>
        StaticCheckBoxWidget(subQuestionWrapper: wrapper, enabled: enabled)
            .getWidget(context, subQuestionWrapper: wrapper);

    Widget radioRow(SubQuestionWrapper checkbox, SubQuestionWrapper radio) {
      final radioOptions = StaticRadioWidget(
        subQuestionWrapper: radio,
        enabled: enabled,
        compact: true,
      ).getWidget(context, radio);
      return LayoutBuilder(
        builder: (context, constraints) {
          final options = Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: radioOptions,
          );
          final label = checkboxes(checkbox).single;
          if (constraints.maxWidth < 300) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, options],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 104, child: label),
              Expanded(child: options),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        _getCheckBox(question, groups[0], 0, true),
        radioRow(groups[1], groups[2]),
        radioRow(groups[3], groups[4]),
        Wrap(spacing: 6, children: checkboxes(groups[5])),
        ...checkboxes(groups[6]),
      ],
    );
  }

  Widget _getCheckBox(QuestionWrapper questionWrapper,
      SubQuestionWrapper subQuestionWrapper, optionIndex, bool enabled) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
      isEnabled: enabled,
      onChange: (_) {
        questionWrapper.forceNotify();
      },
    );
  }
}
