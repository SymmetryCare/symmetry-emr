import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question140436002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140436002({super.key, required this.questionWrapper});

  static const rnDischargeNonVisitId = 140436002;
  static const _physicalTherapyVisitNoteId = 370628002;
  static const _occupationalTherapyVisitNoteId = 380644002;
  static const _legacySupervisionId = 571065002;
  static const _speechTherapyVisitNoteId = 390653002;
  static const disciplineNonVisitIds = {
    180500002,
    190503002,
    200506002,
    210509002,
  };

  static bool usesCompactVisitNoteLayout(BuildContext context, int id) {
    return id == _physicalTherapyVisitNoteId ||
        id == _occupationalTherapyVisitNoteId ||
        (id == _legacySupervisionId &&
            const {37, 38}.contains(FormPatientScope.formIdOf(context)));
  }

  @override
  Widget build(BuildContext context) {
    final id = questionWrapper.question.id;
    final useCompactLayout = usesCompactVisitNoteLayout(context, id);
    if (id == rnDischargeNonVisitId ||
        id == 360618002 ||
        useCompactLayout ||
        id == _speechTherapyVisitNoteId ||
        disciplineNonVisitIds.contains(id)) {
      return _buildAlignedLayout(useCompactLayout: useCompactLayout);
    }
    final isMobile = Responsive.isMobile(context);
    if (!isMobile && const {430708002, 471140002, 551009002}.contains(id)) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            _buildStandardLayout(stackName: constraints.maxWidth < 540),
      );
    }
    return _buildStandardLayout(stackName: isMobile);
  }

  Widget _buildStandardLayout({required bool stackName}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[0],
              ),
              if (stackName) _getNameTextField(),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[1],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[2],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[3],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[4],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[5],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[6],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[7],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[8],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[9],
              ),
              StaticRadioWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[10],
              ),
              StaticTextFieldWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[11],
              ),
            ],
          ),
        ),
        if (!stackName)
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _getNameTextField(),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildAlignedLayout({required bool useCompactLayout}) {
    final groups = questionWrapper.subQuestionWrappers;
    final isRnDischarge = questionWrapper.question.id == rnDischargeNonVisitId;
    final isSpeechTherapy = questionWrapper.question.id == _speechTherapyVisitNoteId;
    final followUp = StaticTextFieldWidget(subQuestionWrapper: groups[11]);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inlineQuestions = width >= 650;
        final inlineName = width >= (useCompactLayout ? 1100 : 920);
        final labelWidth = width * .4;

        Widget questionRow(Widget label, Widget control) {
          if (!inlineQuestions) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, control],
            );
          }
          return Row(
            children: [
              SizedBox(width: labelWidth, child: label),
              Expanded(child: control),
            ],
          );
        }

        final nameField = Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: useCompactLayout ? 382 : 406,
            child: StaticTextFieldWidget(
              subQuestionWrapper: groups[12],
              titleFlex: 1,
              titleWidth: useCompactLayout ? 68 : null,
              valueFlex: isSpeechTherapy || useCompactLayout ? 6 : 5,
            ),
          ),
        );
        final followUpLabel =
            followUp.getTitleWidget(context, groups[11].subQuestion);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: useCompactLayout ? 4 : 12,
          children: [
            questionRow(
              StaticRadioWidget(subQuestionWrapper: groups.first)
                  .getTitleWidget(context, groups.first.subQuestion),
              inlineName
                  ? Row(
                      children: [
                        SizedBox(
                          width: width * (isSpeechTherapy ? .19 : .26),
                          child: _buildRadioOptions(
                            groups.first,
                            useCompactLayout: useCompactLayout,
                          ),
                        ),
                        Expanded(child: nameField),
                      ],
                    )
                  : _buildRadioOptions(
                      groups.first,
                      useCompactLayout: useCompactLayout,
                    ),
            ),
            if (!inlineName) nameField,
            if (useCompactLayout && inlineName) const SizedBox(height: 5),
            if ((isRnDischarge || isSpeechTherapy) && inlineName)
              const SizedBox(height: 2),
            for (final group in groups.skip(1).take(10))
              questionRow(
                StaticRadioWidget(subQuestionWrapper: group)
                    .getTitleWidget(context, group.subQuestion),
                _buildRadioOptions(group, useCompactLayout: useCompactLayout),
              ),
            questionRow(
              isSpeechTherapy || useCompactLayout
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: useCompactLayout ? 450 : 490,
                        child: followUpLabel,
                      ),
                    )
                  : followUpLabel,
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: useCompactLayout
                      ? 300
                      : isRnDischarge || isSpeechTherapy
                      ? 346
                      : 338,
                  child: ChangeNotifierProvider.value(
                    value: groups[11],
                    child: Consumer<SubQuestionWrapper>(
                      builder: (context, group, _) =>
                          followUp.getOptionsWidgets(context, group).single,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRadioOptions(
    SubQuestionWrapper group, {
    required bool useCompactLayout,
  }) {
    final id = questionWrapper.question.id;
    return ChangeNotifierProvider.value(
      value: group,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, group, _) {
          final options = group.subQuestion.options;
          final firstOptionWidth = useCompactLayout ? 80.0 : 96.0;
          Widget radio(int index) => StaticRadioElement(
                subQueWrapper: group,
                optionIndex: index,
                compact: true,
                tightLabel: true,
              );
          Widget wrappedOptions() => Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in options)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: option == options.first ? firstOptionWidth : 0,
                  ),
                  child: radio(option.index),
                ),
            ],
          );

          if ((useCompactLayout ||
                  id == rnDischargeNonVisitId ||
                  id == _speechTherapyVisitNoteId) &&
              options.length == 3) {
            return LayoutBuilder(
              builder: (context, constraints) {
                if (useCompactLayout && constraints.maxWidth < 230) {
                  return wrappedOptions();
                }
                final narrow = constraints.maxWidth < 300;
                return Row(
                  spacing: 8,
                  children: [
                    SizedBox(
                      width: narrow
                          ? constraints.maxWidth * .22
                          : firstOptionWidth,
                      child: radio(options[0].index),
                    ),
                    SizedBox(
                      width: narrow
                          ? constraints.maxWidth * .20
                          : useCompactLayout
                          ? 52
                          : 64,
                      child: radio(options[1].index),
                    ),
                    Flexible(child: radio(options[2].index)),
                  ],
                );
              },
            );
          }
          if (disciplineNonVisitIds.contains(id) && options.length == 3) {
            return Row(
              spacing: 8,
              children: [
                SizedBox(width: 96, child: radio(options[0].index)),
                SizedBox(width: 64, child: radio(options[1].index)),
                Flexible(child: radio(options[2].index)),
              ],
            );
          }
          return wrappedOptions();
        },
      ),
    );
  }

  Widget _getNameTextField() {
    return StaticTextFieldWidget(
      subQuestionWrapper: questionWrapper.subQuestionWrappers[12],
    );
  }
}
