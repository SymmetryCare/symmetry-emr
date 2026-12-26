import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question140438001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140438001({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final wrappers = questionWrapper.subQuestionWrappers;
    final fontSize = FormBuilderTextStyle.normal10style.fontSize!;
    final textScale = MediaQuery.textScalerOf(context).scale(fontSize) / 14;
    const gap = 20.0;
    final labelWidth = 18 + 58 * textScale;
    final minFieldWidth = labelWidth + 24 + 85 * textScale;
    final dropdownWidth = 48 + 335 * textScale;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns =
            ((width + gap) / (minFieldWidth + gap)).floor().clamp(1, 3);
        final cellWidth =
            ((width - (columns - 1) * gap) / columns).floorToDouble();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10.h,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: dropdownWidth),
              child: StaticDropdownWidget(
                subQuestionWrapper: wrappers.first,
                minInlineWidth: dropdownWidth,
              ),
            ),
            Wrap(
              spacing: gap,
              runSpacing: 10.h,
              children: [
                for (final wrapper in wrappers.skip(1).take(6))
                  SizedBox(
                    width: cellWidth,
                    child: StaticTextFieldWidget(
                      subQuestionWrapper: wrapper,
                      titleWidth:
                          cellWidth >= minFieldWidth ? labelWidth : null,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
