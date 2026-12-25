import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10001008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

class Question691122001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question691122001({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    if (questionWrapper.question.id == 681119001) {
      return PatientIncidentNotificationRows(
        questionWrapper: questionWrapper,
        includeTime: true,
      );
    }
    final bool isMobile = Responsive.isMobile(context);
    return Column(
      spacing: 10.h,
      children: List.generate(3, (index) {
        final baseIndex = index * 3;
        return _buildQuestionRow(
            checkBoxIndex: baseIndex,
            textFieldIndex: baseIndex + 1,
            dateTimeFieldIndex: baseIndex + 2,
            isMobile: isMobile);
      }),
    );
  }

  Widget _buildQuestionRow({
    required int checkBoxIndex,
    required int textFieldIndex,
    required int dateTimeFieldIndex,
    required bool isMobile,
  }) {
    return LayoutBuilder(
        builder: (context, constraints) =>
            isMobile || constraints.maxWidth < 700
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper:
                            questionWrapper.subQuestionWrappers[checkBoxIndex],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 28),
                        child: Column(
                          children: [
                            StaticTextFieldWidget(
                              subQuestionWrapper: questionWrapper
                                  .subQuestionWrappers[textFieldIndex],
                            ),
                            StaticDateTimeFieldElement(
                              subQuestionWrapper: questionWrapper
                                  .subQuestionWrappers[dateTimeFieldIndex],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      StaticCheckBoxWidget(
                        subQuestionWrapper:
                            questionWrapper.subQuestionWrappers[checkBoxIndex],
                      ),
                      Expanded(
                        flex: 2,
                        child: StaticTextFieldWidget(
                          subQuestionWrapper: questionWrapper
                              .subQuestionWrappers[textFieldIndex],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: StaticDateTimeFieldElement(
                          subQuestionWrapper: questionWrapper
                              .subQuestionWrappers[dateTimeFieldIndex],
                        ),
                      ),
                    ],
                  ));
  }
}

class PatientIncidentNotificationRows extends StatelessWidget {
  const PatientIncidentNotificationRows({
    super.key,
    required this.questionWrapper,
    this.includeTime = false,
  });

  final QuestionWrapper questionWrapper;
  final bool includeTime;

  @override
  Widget build(BuildContext context) {
    final groups = questionWrapper.subQuestionWrappers;
    return Column(
      spacing: 10,
      children: [
        for (var index = 0; index < groups.length; index += 3)
          _buildRow(
              context, groups[index], groups[index + 1], groups[index + 2]),
      ],
    );
  }

  Widget _buildRow(
    BuildContext context,
    SubQuestionWrapper checkboxGroup,
    SubQuestionWrapper nameGroup,
    SubQuestionWrapper dateGroup,
  ) {
    final name = StaticTextFieldWidget(subQuestionWrapper: nameGroup);
    final date = StaticDateFieldWidget(subQuestionWrapper: dateGroup);
    final checkbox = StaticCheckBoxWidget(subQuestionWrapper: checkboxGroup);
    final dateWidth = includeTime ? 300.0 : 134.0;
    final dateLabelWidth = includeTime ? 82.0 : 52.0;

    final nameRow = Row(
      children: [
        SizedBox(width: 24, child: checkbox),
        SizedBox(
          width: includeTime ? 120 : 122,
          child: name.getTitleWidget(context, nameGroup.subQuestion),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: nameGroup,
            builder: (context, _) =>
                name.getOptionsWidgets(context, nameGroup).single,
          ),
        ),
      ],
    );
    final dateRow = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        SizedBox(
          width: dateLabelWidth,
          child: includeTime
              ? TitleDescription(title: dateGroup.subQuestion.title)
              : date.getTitleWidget(context, dateGroup.subQuestion),
        ),
        SizedBox(
          width: dateWidth,
          child: includeTime
              ? StaticDateTimeFieldElement(
                  subQuestionWrapper: dateGroup,
                  separateFields: true,
                  separateFieldPadding: 8,
                )
              : ListenableBuilder(
                  listenable: dateGroup,
                  builder: (context, _) =>
                      date.getOptionsWidgets(context, dateGroup, false).single,
                ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < (includeTime ? 618 : 480)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              nameRow,
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 24),
                child: dateRow,
              ),
            ],
          );
        }
        return Row(
          spacing: 8,
          children: [
            if (includeTime)
              Expanded(child: nameRow)
            else
              SizedBox(width: 250, child: nameRow),
            SizedBox(width: dateLabelWidth + dateWidth, child: dateRow),
          ],
        );
      },
    );
  }
}
