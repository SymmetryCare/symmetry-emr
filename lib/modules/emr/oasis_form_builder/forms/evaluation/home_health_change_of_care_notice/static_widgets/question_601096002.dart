import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question601096002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question601096002({super.key, required this.questionWrapper});

  static const _columnGap = 16.0;
  static const _rowGap = 12.0;
  static const _labelGap = 10.0;
  static const _identificationLabelWidth = 148.0;
  static const _detailLabelWidth = 72.0;
  static const _minInputWidth = 84.0;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final minIdentificationWidth =
            (_identificationLabelWidth + _minInputWidth) * textScale +
                _labelGap;
        final identificationColumns =
            _columnsThatFit(width, minIdentificationWidth);
        final detailColumns = identificationColumns == 3
            ? 3
            : math.min(
                2,
                _columnsThatFit(
                  width,
                  (_detailLabelWidth + _minInputWidth) * textScale + _labelGap,
                ),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _rowGap,
          children: [
            _fields([0, 1, 11], width, identificationColumns, textScale),
            Text('Patient Name:', style: FormBuilderTextStyle.bold10Style),
            _fields(
              [2, 3, 4, 5, 6, 7, 8, 9, 10],
              width,
              detailColumns,
              textScale,
            ),
          ],
        );
      },
    );
  }

  int _columnsThatFit(double width, double minPairWidth) =>
      ((width + _columnGap) / (minPairWidth + _columnGap))
          .floor()
          .clamp(1, 3)
          .toInt();

  Widget _fields(
    List<int> indices,
    double width,
    int columns,
    double textScale,
  ) {
    final pairWidth =
        ((width - (columns - 1) * _columnGap) / columns).floorToDouble();
    return Wrap(
      spacing: _columnGap,
      runSpacing: _rowGap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final index in indices)
          SizedBox(width: pairWidth, child: _field(index, textScale)),
      ],
    );
  }

  Widget _field(int index, double textScale) {
    final wrapper = questionWrapper.subQuestionWrappers[index];
    final labelStyle = FormBuilderTextStyle.enableDisableHtmlStyle(true);
    labelStyle['body']!.margin = Margins.zero;
    final labelWidth =
        (index < 2 ? _identificationLabelWidth : _detailLabelWidth) * textScale;
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = math.min(_labelGap, constraints.maxWidth * 0.05);
        return Row(
          spacing: gap,
          children: [
            SizedBox(
              width: math.min(labelWidth, constraints.maxWidth * 0.55),
              child: Html(data: wrapper.subQuestion.title, style: labelStyle),
            ),
            Expanded(
              child: StaticTextFieldWidget(
                subQuestionWrapper: wrapper,
                showTitle: false,
              ),
            ),
          ],
        );
      },
    );
  }
}
