import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

/// Height & Weight block of the visit notes (SN / PT / OT visit notes).
///
/// Widths are plain logical pixels capped with [ConstrainedBox] instead of
/// ScreenUtil `.w` values: the form builder runs ScreenUtil with its default
/// 360-wide design size, so `70.w` turned into ~330 px on desktop and the row
/// overflowed the half-width card.
class Question360604003 extends StatelessWidget {
  const Question360604003({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  static const double _labelWidth = 64;
  static const double _fieldMaxWidth = 180;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            customHeight(18.h),
            _measureRow('Height', 'inches', que.subQuestionWrappers[0]),
            customHeight(16.h),
            _measureRow('Weight', 'pounds', que.subQuestionWrappers[1]),
            customHeight(8.h),
            StaticCheckBoxWidget(
              subQuestionWrapper: que.subQuestionWrappers[2],
            ),
          ],
        );
      }),
    );
  }

  Widget _measureRow(String label, String unit, SubQuestionWrapper sub) {
    final isSkilledNursingVisitNote = queWrapper.question.id == 360604003;
    final isDischargeVisitNote = queWrapper.question.id == 430694003;
    final usesVitalsLabelStyle = isSkilledNursingVisitNote ||
        queWrapper.question.id == 300530003 ||
        isDischargeVisitNote;
    final textStyle = usesVitalsLabelStyle
        ? FormBuilderTextStyle.normal10style
        : FormBuilderTextStyle.regular10style;
    // The field sits below a 5 px gap after the empty title row.
    final textPadding = isSkilledNursingVisitNote
        ? const EdgeInsets.only(top: 5)
        : EdgeInsets.zero;

    final field = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _fieldMaxWidth),
      child: StaticTextFieldWidget(subQuestionWrapper: sub),
    );
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: _labelWidth,
          child: Padding(
            padding: textPadding,
            child: Text(label, style: textStyle),
          ),
        ),
        Flexible(child: field),
        const SizedBox(width: 10),
        Padding(
          padding: textPadding,
          child: Text(unit, style: textStyle),
        ),
      ],
    );
    if (!isDischargeVisitNote) return row;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth >= 215 * scale && scale <= 1.25) return row;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(label, style: textStyle),
            Row(
              spacing: 10,
              children: [
                Flexible(child: field),
                Text(unit, style: textStyle),
              ],
            ),
          ],
        );
      },
    );
  }
}
