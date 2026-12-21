import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question140436002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140436002({super.key, required this.questionWrapper});

  static const rnDischargeNonVisitId = 140436002;
  static const _speechTherapyVisitNoteId = 390653002;
  static const disciplineNonVisitIds = {
    180500002,
    190503002,
    200506002,
    210509002,
  };

  @override
  Widget build(BuildContext context) {
    final id = questionWrapper.question.id;
    if (id == rnDischargeNonVisitId ||
        id == 360618002 ||
        id == _speechTherapyVisitNoteId ||
        disciplineNonVisitIds.contains(id)) {
      return _buildAlignedLayout();
    }
    final isMobile = Responsive.isMobile(context);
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
              if (isMobile) _getNameTextField(),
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
        if (!isMobile)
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

  Widget _buildAlignedLayout() {
    final groups = questionWrapper.subQuestionWrappers;
    final isRnDischarge = questionWrapper.question.id == rnDischargeNonVisitId;
    final isSpeechTherapy = questionWrapper.question.id == _speechTherapyVisitNoteId;
    final name = StaticTextFieldWidget(
      subQuestionWrapper: groups[12],
      titleFlex: 1,
      valueFlex: isSpeechTherapy ? 6 : 5,
    );
    final followUp = StaticTextFieldWidget(subQuestionWrapper: groups[11]);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inlineQuestions = width >= 650;
        final inlineName = width >= 920;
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
          child: SizedBox(width: 406, child: name),
        );
        final followUpLabel =
            followUp.getTitleWidget(context, groups[11].subQuestion);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            questionRow(
              StaticRadioWidget(subQuestionWrapper: groups.first)
                  .getTitleWidget(context, groups.first.subQuestion),
              inlineName
                  ? Row(
                      children: [
                        SizedBox(
                          width: width * (isSpeechTherapy ? .19 : .26),
                          child: _buildRadioOptions(groups.first),
                        ),
                        Expanded(child: nameField),
                      ],
                    )
                  : _buildRadioOptions(groups.first),
            ),
            if (!inlineName) nameField,
            if ((isRnDischarge || isSpeechTherapy) && inlineName)
              const SizedBox(height: 2),
            for (final group in groups.skip(1).take(10))
              questionRow(
                StaticRadioWidget(subQuestionWrapper: group)
                    .getTitleWidget(context, group.subQuestion),
                _buildRadioOptions(group),
              ),
            questionRow(
              isSpeechTherapy
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(width: 490, child: followUpLabel),
                    )
                  : followUpLabel,
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: isRnDischarge || isSpeechTherapy ? 346 : 338,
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

  Widget _buildRadioOptions(SubQuestionWrapper group) {
    final id = questionWrapper.question.id;
    return ChangeNotifierProvider.value(
      value: group,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, group, _) {
          final options = group.subQuestion.options;
          Widget radio(int index) => StaticRadioElement(
                subQueWrapper: group,
                optionIndex: index,
                compact: true,
                tightLabel: true,
              );
          if ((id == rnDischargeNonVisitId || id == _speechTherapyVisitNoteId) &&
              options.length == 3) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 300;
                return Row(
                  spacing: 8,
                  children: [
                    SizedBox(
                      width: narrow ? constraints.maxWidth * .22 : 96,
                      child: radio(options[0].index),
                    ),
                    SizedBox(
                      width: narrow ? constraints.maxWidth * .20 : 64,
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
          return Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in options)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: option == options.first ? 96 : 0,
                  ),
                  child: radio(option.index),
                ),
            ],
          );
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
