import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/static_decoration.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10018002 extends StatelessWidget {
  const Question10018002({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    if (queWrapper.question.id == 10018002 ||
        queWrapper.question.id == 360610001) {
      return ChangeNotifierProvider.value(
        value: queWrapper,
        child: Consumer<QuestionWrapper>(
          builder: (context, question, _) => _buildStatus(context, question),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StaticDateFieldWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[0]),
        StaticCheckBoxWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[1]),
        StaticCheckBoxWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[2]),
        StaticCheckBoxWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[3]),
        customHeight(20.h),
        ChangeNotifierProvider<QuestionWrapper>.value(
          value: queWrapper,
          child: Consumer<QuestionWrapper>(
              builder: (BuildContext context, que, Widget? child) {
            return Responsive.isMobile(context)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _getCheckBox(que, que.subQuestionWrappers[4], 0, true),
                      StaticRadioWidget(
                        subQuestionWrapper: que.subQuestionWrappers[5],
                        enabled: que.subQuestionWrappers[4].subQuestion.options
                            .first.selected,
                      )
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _getCheckBox(que, que.subQuestionWrappers[4], 0, true),
                      Flexible(
                        child: StaticRadioWidget(
                          subQuestionWrapper: que.subQuestionWrappers[5],
                          enabled: que.subQuestionWrappers[4].subQuestion
                              .options.first.selected,
                        ),
                      ),
                    ],
                  );
          }),
        ),
        customHeight(20.h),
        StaticCheckBoxWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[6]),
        StaticRadioWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[7]),
        StaticCheckBoxWidget(
            subQuestionWrapper: queWrapper.subQuestionWrappers[8]),
      ],
    );
  }

  Widget _buildStatus(BuildContext context, QuestionWrapper question) {
    final isVisitNote = question.question.id == 360610001;
    final groups = question.subQuestionWrappers;
    final bm = groups[0];
    final bmOption = bm.subQuestion.options.first;

    List<Widget> checkboxes(int index) =>
        StaticCheckBoxWidget(subQuestionWrapper: groups[index])
            .getWidget(context, subQuestionWrapper: groups[index]);

    List<Widget> radios(int index, {bool enabled = true}) => StaticRadioWidget(
          subQuestionWrapper: groups[index],
          enabled: enabled,
          compact: true,
        ).getWidget(context, groups[index]);

    Widget choices(List<Widget> options) => Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: options,
        );

    Widget label(String text) => Html(
          data: text,
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        );

    final dateField = SizedBox(
      width: isVisitNote ? 160 : 188,
      child: StaticDateFieldElement(
        initialDate: DateTime.tryParse(bmOption.value),
        onDateChange: (date) =>
            bm.updateTextFieldValue(bmOption.index, date.toIso8601String()),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / (isVisitNote ? 174 : 152))
            .floor()
            .clamp(1, 3);

        Widget labelled(Widget heading, List<Widget> options,
            {double labelWidth = 112}) {
          if (constraints.maxWidth < 445) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, choices(options)],
            );
          }
          return Row(
            children: [
              SizedBox(width: labelWidth, child: heading),
              Expanded(child: choices(options)),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            if (isVisitNote)
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [label(bmOption.label), dateField],
              )
            else ...[
              label(bmOption.label),
              dateField,
            ],
            labelled(label(groups[1].subQuestion.title), checkboxes(1)),
            labelled(label(groups[2].subQuestion.title), checkboxes(2)),
            Wrap(
              children: [
                for (final option in checkboxes(3))
                  SizedBox(
                      width: constraints.maxWidth / columns, child: option),
              ],
            ),
            if (isVisitNote) const SizedBox(height: 8),
            labelled(
              _getCheckBox(question, groups[4], 0, true),
              radios(5, enabled: groups[4].subQuestion.options.first.selected),
              labelWidth: isVisitNote ? 122 : 138,
            ),
            if (isVisitNote) const SizedBox(height: 8),
            label(groups[6].subQuestion.title),
            choices(checkboxes(6)),
            choices(radios(7)),
            ...checkboxes(8),
          ],
        );
      },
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
