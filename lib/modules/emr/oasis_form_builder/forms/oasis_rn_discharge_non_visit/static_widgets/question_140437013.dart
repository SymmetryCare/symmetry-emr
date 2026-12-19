import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_time_picker_widget.dart';

class Question140437013 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140437013({super.key, required this.questionWrapper});

  static const transferSummaryId = 50145011;
  static const disciplineNonVisitIds = {
    180499011,
    190502011,
    200505011,
    210508011,
    220511011,
  };

  @override
  Widget build(BuildContext context) {
    final id = questionWrapper.question.id;
    if (id == transferSummaryId || disciplineNonVisitIds.contains(id)) {
      return ListenableBuilder(
        listenable: questionWrapper,
        builder: (context, _) => _buildDisciplineCoordination(context),
      );
    }
    final isMobile = Responsive.isMobile(context);
    return Column(
      children: [
        StaticCheckBoxWidget(
            subQuestionWrapper: questionWrapper.subQuestionWrappers[0]),
        sbh(15),
        isMobile
            ? Column(
                children: [
                  StaticDateFieldWidget(
                    subQuestionWrapper: questionWrapper.subQuestionWrappers[1],
                  ),
                  sbh(10),
                  StaticTimePickerWidget(
                    subQuestionWrapper: questionWrapper.subQuestionWrappers[2],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: StaticDateFieldWidget(
                      subQuestionWrapper:
                          questionWrapper.subQuestionWrappers[1],
                    ),
                  ),
                  sbw(10),
                  Expanded(
                    child: StaticTimePickerWidget(
                      subQuestionWrapper:
                          questionWrapper.subQuestionWrappers[2],
                    ),
                  ),
                ],
              ),
        sbh(15),
        StaticTextFieldWidget(
          subQuestionWrapper: questionWrapper.subQuestionWrappers[3],
        ),
      ],
    );
  }

  Widget _buildDisciplineCoordination(BuildContext context) {
    final isTransferSummary = questionWrapper.question.id == transferSummaryId;
    final groups = questionWrapper.subQuestionWrappers;
    final checkbox = StaticCheckBoxWidget(subQuestionWrapper: groups[0]);
    final options = checkbox.getWidget(context, subQuestionWrapper: groups[0]);
    final date = StaticDateFieldWidget(subQuestionWrapper: groups[1]);
    final time = StaticTimePickerWidget(subQuestionWrapper: groups[2]);
    final details = StaticTextFieldWidget(subQuestionWrapper: groups[3]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: isTransferSummary ? 12 : 10,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final minTableWidth = isTransferSummary ? 610 : 590;
            if (constraints.maxWidth >= minTableWidth && options.length == 14) {
              return Table(
                columnWidths: {
                  0: const FlexColumnWidth(21),
                  1: FlexColumnWidth(isTransferSummary ? 23 : 22),
                  2: FlexColumnWidth(isTransferSummary ? 31 : 32),
                  3: const FlexColumnWidth(25),
                  4: const FixedColumnWidth(58),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(children: options.take(5).toList()),
                  TableRow(children: [
                    ...options.skip(5).take(4),
                    const SizedBox.shrink(),
                  ]),
                  TableRow(children: [
                    ...options.skip(9).take(4),
                    const SizedBox.shrink(),
                  ]),
                  TableRow(children: [
                    options.last,
                    for (var i = 0; i < 4; i++) const SizedBox.shrink(),
                  ]),
                ],
              );
            }
            return Wrap(spacing: 14, runSpacing: 4, children: options);
          },
        ),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _labelledDischargeField(
              label: date.getTitleWidget(context, groups[1].subQuestion),
              field: date.getOptionsWidgets(context, groups[1], false).single,
              width: isTransferSummary ? 170 : 184,
            ),
            _labelledDischargeField(
              label: time.getTitleWidget(context, groups[2].subQuestion),
              field: time.getOptionsWidgets(context, groups[2], false).single,
              labelWidth: 58,
              width: isTransferSummary ? 176 : 188,
            ),
          ],
        ),
        _labelledDischargeField(
          label: details.getTitleWidget(context, groups[3].subQuestion),
          field: details.getOptionsWidgets(context, groups[3]).single,
          width: isTransferSummary ? 378 : 316,
        ),
      ],
    );
  }
}

class DisciplineDischargeInstructions extends StatelessWidget {
  const DisciplineDischargeInstructions(
      {super.key, required this.questionWrapper});

  static const transferSummaryId = 50145010;
  static const questionIds = {
    180499010,
    190502010,
    200505010,
    210508010,
    220511010,
    transferSummaryId,
  };

  final QuestionWrapper questionWrapper;

  @override
  Widget build(BuildContext context) {
    final isTransferSummary = questionWrapper.question.id == transferSummaryId;
    final groups = questionWrapper.subQuestionWrappers;
    final recipient = StaticCheckBoxWidget(subQuestionWrapper: groups[0]);
    final instructions = StaticTextFieldWidget(subQuestionWrapper: groups[1]);

    return ListenableBuilder(
      listenable: questionWrapper,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isTransferSummary ? 214 : 156,
                child: recipient.getTitleWidget(context, groups[0].subQuestion),
              ),
              ...recipient.getWidget(context, subQuestionWrapper: groups[0]),
            ],
          ),
          _labelledDischargeField(
            label: instructions.getTitleWidget(context, groups[1].subQuestion),
            field: instructions.getOptionsWidgets(context, groups[1]).single,
            labelWidth: 166,
            width: isTransferSummary ? 356 : 316,
          ),
          StaticCheckBoxWidget(subQuestionWrapper: groups[2]),
        ],
      ),
    );
  }
}

Widget _labelledDischargeField({
  required Widget label,
  required Widget field,
  double labelWidth = 146,
  double width = 316,
}) {
  return Wrap(
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(width: labelWidth, child: label),
      SizedBox(width: width, child: field),
    ],
  );
}
