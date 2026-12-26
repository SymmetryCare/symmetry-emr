import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

class Question10027001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;
  final String title1;
  final String title2;

  const Question10027001({
    super.key,
    required this.questionWrapper,
    required this.title1,
    required this.title2,
  });

  static const _columnGap = 24.0;
  static const _divider = Divider(height: 40);

  @override
  Widget build(BuildContext context) {
    final wrappers = questionWrapper.subQuestionWrappers;
    final fontSize = FormBuilderTextStyle.normal10style.fontSize!;
    final textScale = MediaQuery.textScalerOf(context).scale(fontSize) / 14;
    final minInlineWidth = 360 * textScale;
    Widget field(SubQuestionWrapper wrapper) => StaticDropdownWidget(
      subQuestionWrapper: wrapper,
          minInlineWidth: minInlineWidth,
        );
    final left = [
      ...wrappers.getRange(0, 5).map(field),
      const TitleDescription(title: '<b>Respiratory Therapies</b>'),
      ...wrappers.getRange(5, 17).map(field),
    ];
    final right = [
      ...wrappers.getRange(17, 30).map(field),
      const TitleDescription(title: '<b>None of the Above</b>'),
      field(wrappers[30]),
    ];

    final legend =
        _heading('0 - No\n1 - Yes\n - - Not assessed / No information');
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns =
            constraints.maxWidth >= 2 * 230 * textScale + _columnGap;
        final inlineLegend =
            constraints.maxWidth >= 2 * minInlineWidth + _columnGap;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 30),
            if (!inlineLegend) ...[legend, _divider],
            if (twoColumns) ...[
              _paired(
                inlineLegend
                    ? Row(
                        spacing: 12,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: legend),
                          Flexible(child: _heading(title1, centered: true)),
                        ],
                      )
                    : _heading(title1, centered: true),
                Align(
                  alignment:
                      inlineLegend ? Alignment.centerRight : Alignment.center,
                  child: _heading(title2, centered: true),
                ),
              ),
              _divider,
              _paired(_heading('Cancer Treatments'), _heading('Other')),
              _divider,
              for (var row = 0; row < left.length; row++) ...[
                _paired(left[row], row < right.length ? right[row] : null),
                _divider,
              ],
            ] else ...[
              _heading(title1, centered: true),
              _divider,
              _heading('Cancer Treatments'),
              _divider,
              for (final row in left) ...[row, _divider],
              _heading(title2, centered: true),
              _divider,
              _heading('Other'),
              _divider,
              for (final row in right) ...[row, _divider],
            ],
          ],
        );
      },
    );
  }

  Widget _paired(Widget left, Widget? right) => Row(
        spacing: _columnGap,
        children: [
      Expanded(child: left),
          Expanded(child: right ?? const SizedBox.shrink()),
        ],
      );

  Widget _heading(String title, {bool centered = false}) => Text(
        title,
        style: FormBuilderTextStyle.bold10Style,
        textAlign: centered ? TextAlign.center : TextAlign.start,
      );
}
