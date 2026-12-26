import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10002001.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10016002 extends StatelessWidget {
  const Question10016002({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (que.question.id == 10016002 ||
            que.question.id == 360608001 ||
            que.question.id == 430698001 ||
            que.question.id == 470757001 ||
            !Responsive.isMobile(context)) {
          return _buildAlignedStatus(context, que);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[0]),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[1]),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[2]),
            ...List.generate(
              7,
              (index) {
                return Responsive.isMobile(context)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _getCheckBox(
                              que,
                              que.subQuestionWrappers[[
                                3,
                                6,
                                8,
                                10,
                                12,
                                14,
                                16,
                                18
                              ].elementAt(index)],
                              0,
                              true),
                          index == 0
                              ? Row(
                                  spacing: 0,
                                  children: [
                                    Expanded(
                                      // width: 150.w,
                                      child: StaticRadioWidget(
                                        subQuestionWrapper:
                                            que.subQuestionWrappers[4],
                                        enabled: que.subQuestionWrappers[3]
                                            .subQuestion.options.first.selected,
                                      ),
                                    ),
                                    SizedBox(
                                      // width: 140.w,
                                      child: StaticCheckBoxWidget(
                                          subQuestionWrapper:
                                              que.subQuestionWrappers[5]),
                                    )
                                  ],
                                )
                              : index == 1
                                  ? HorizontalTextFields(
                                      subQuestionWrapper:
                                          que.subQuestionWrappers[7],
                                      option1Index: 0,
                                      option2Index: 1,
                                      // maxWidth: 120.w,
                                      labelWidth: 20.w, textfieldWidth: 100.w,
                                    )
                                  : index == 2
                                      ? StaticCheckBoxWidget(
                                          subQuestionWrapper:
                                              que.subQuestionWrappers[9],
                                          columnCount: 4,
                                        )
                                      : StaticRadioWidget(
                                          subQuestionWrapper:
                                              que.subQuestionWrappers[[
                                            11,
                                            13,
                                            15,
                                            17
                                          ].elementAt(index - 3)],
                                          enabled: que
                                              .subQuestionWrappers[[
                                            3,
                                            6,
                                            8,
                                            10,
                                            12,
                                            14,
                                            16,
                                            18
                                          ].elementAt(index)]
                                              .subQuestion
                                              .options
                                              .first
                                              .selected,
                                        )
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _getCheckBox(
                                que,
                                que.subQuestionWrappers[[
                                  3,
                                  6,
                                  8,
                                  10,
                                  12,
                                  14,
                                  16,
                                  18
                                ].elementAt(index)],
                                0,
                                true),
                          ),
                          Expanded(
                              flex: 3,
                              child: index == 0
                                  ? Row(
                                      spacing: 0,
                                      // runSpacing: 0,
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: StaticRadioWidget(
                                            subQuestionWrapper:
                                                que.subQuestionWrappers[4],
                                            enabled: que
                                                .subQuestionWrappers[3]
                                                .subQuestion
                                                .options
                                                .first
                                                .selected,
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: StaticCheckBoxWidget(
                                              subQuestionWrapper:
                                                  que.subQuestionWrappers[5]),
                                        )
                                      ],
                                    )
                                  : index == 1
                                      ? HorizontalTextFields(
                                          subQuestionWrapper:
                                              que.subQuestionWrappers[7],
                                          option1Index: 0,
                                          option2Index: 1,
                                          // maxWidth: 120.w,
                                          labelWidth: 20.w,
                                          textfieldWidth: 100.w,
                                        )
                                      : index == 2
                                          ? StaticCheckBoxWidget(
                                              subQuestionWrapper:
                                                  que.subQuestionWrappers[9])
                                          : StaticRadioWidget(
                                              subQuestionWrapper:
                                                  que.subQuestionWrappers[[
                                                11,
                                                13,
                                                15,
                                                17
                                              ].elementAt(index - 3)],
                                              enabled: que
                                                  .subQuestionWrappers[[
                                                3,
                                                6,
                                                8,
                                                10,
                                                12,
                                                14,
                                                16,
                                                18
                                              ].elementAt(index)]
                                                  .subQuestion
                                                  .options
                                                  .first
                                                  .selected,
                                            )),
                        ],
                      );
              },
            ),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[18]),
          ],
        );
      }),
    );
  }

  Widget _buildAlignedStatus(BuildContext context, QuestionWrapper question) {
    final groups = question.subQuestionWrappers;
    final isSkilledNursingVisitNote = question.question.id == 360608001;

    List<Widget> checkboxes(int index) =>
        StaticCheckBoxWidget(subQuestionWrapper: groups[index])
            .getWidget(context, subQuestionWrapper: groups[index]);

    Widget checkbox(int index) =>
        _getCheckBox(question, groups[index], 0, true);

    List<Widget> radios(int index, int gate) => StaticRadioWidget(
          subQuestionWrapper: groups[index],
          enabled: groups[gate].subQuestion.options.first.selected,
          compact: true,
        ).getWidget(context, groups[index]);

    Widget options(List<Widget> children) => Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final labelWidth = isSkilledNursingVisitNote ? 216.0 : 174.0;
        final sideBySide = constraints.maxWidth >= 490;

        Widget row(Widget label, Widget content) {
          if (sideBySide) {
            return Row(
              children: [
                SizedBox(width: labelWidth, child: label),
                Expanded(child: content),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              Padding(padding: const EdgeInsets.only(left: 28), child: content),
            ],
          );
        }

        final heartSounds = checkboxes(0);
        final symptoms = checkboxes(1);
        final circulation = [
          row(heartSounds.first, heartSounds.last),
          row(symptoms.first, symptoms.last),
          ...checkboxes(2),
          row(checkbox(3), options([...radios(4, 3), ...checkboxes(5)])),
          row(
            checkbox(6),
            _buildPedalFields(
              groups[7],
              maxWidth: isSkilledNursingVisitNote ? 340 : 300,
            ),
          ),
        ];
        final edema = [
          row(checkbox(8), options(checkboxes(9))),
          for (final gate in [10, 12, 14, 16])
            row(checkbox(gate), options(radios(gate + 1, gate))),
          ...checkboxes(18),
        ];

        Widget column(List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isSkilledNursingVisitNote ? 8 : 4,
          children: children,
        );

        if (isSkilledNursingVisitNote && constraints.maxWidth >= 1080) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 32,
            children: [
              Expanded(child: column(circulation)),
              Expanded(child: column(edema)),
            ],
          );
        }
        return column([...circulation, ...edema]);
      },
    );
  }

  Widget _buildPedalFields(
    SubQuestionWrapper wrapper, {
    required double maxWidth,
  }) {
    final question = wrapper.subQuestion;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Row(
          spacing: 12,
          children: [
            for (final option in question.options)
              Expanded(
                child: Row(
                  spacing: 4,
                  children: [
                    Html(
                      data: option.label,
                      shrinkWrap: true,
                      style: FormBuilderTextStyle.htmlTextStyle(false),
                    ),
                    Expanded(
                      child: StaticTextFieldElement(
                        option: option,
                        subQuestion: question,
                        onUpdate: wrapper.updateTextFieldValue,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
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
