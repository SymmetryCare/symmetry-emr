import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10015004 extends StatelessWidget {
  const Question10015004({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (BuildContext context, que, Widget? child) {
          final mainOptionSelected =
              que.subQuestionWrappers[0].subQuestion.options.first.selected;
          return _buildResponsiveLungSounds(que, !mainOptionSelected);
        },
      ),
    );
  }

  Widget _buildHeading(QuestionWrapper question) {
    final firstGroup = question.subQuestionWrappers.first;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Html(
          data: firstGroup.subQuestion.title,
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        ),
        SubQuestionCheckbox(
          subQuestionWrapper: firstGroup,
          optionIndex: 0,
        ),
      ],
    );
  }

  Widget _buildResponsiveLungSounds(QuestionWrapper question, bool enabled) {
    final groups = question.subQuestionWrappers;
    final headings = groups[1].subQuestion.options;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            _buildHeading(question),
            if (constraints.maxWidth >= 425 * scale)
              _buildAlignedTable(groups, enabled)
            else
              for (final group in groups.skip(2))
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Html(
                      data: group.subQuestion.title,
                      style:
                          FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        for (final (index, heading) in headings.indexed)
                          SubQuestionCheckbox(
                            subQuestionWrapper: group,
                            optionIndex: index,
                            displayLabel: heading.label,
                            isEnabled: enabled,
                          ),
                      ],
                    ),
                  ],
                ),
          ],
        );
      },
    );
  }

  Widget _buildAlignedTable(List<SubQuestionWrapper> groups, bool enabled) {
    final headings = groups[1].subQuestion.options;
    Widget label(String text, {bool centered = false}) {
      final style = FormBuilderTextStyle.enableDisableHtmlStyle(enabled);
      style['body']!
        ..margin = Margins.zero
        ..textAlign = centered ? TextAlign.center : TextAlign.start;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        child: Html(data: text, style: style),
      );
    }

    return Table(
      columnWidths: const {0: FlexColumnWidth(1.45)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            for (final heading in headings)
              label(heading.label, centered: true),
          ],
        ),
        for (final group in groups.skip(2))
          TableRow(
            children: [
              label(group.subQuestion.title),
              for (var index = 0; index < headings.length; index++)
                Align(
                  alignment: Alignment.center,
                  child: SubQuestionCheckbox(
                    subQuestionWrapper: group,
                    optionIndex: index,
                    isEnabled: enabled,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
