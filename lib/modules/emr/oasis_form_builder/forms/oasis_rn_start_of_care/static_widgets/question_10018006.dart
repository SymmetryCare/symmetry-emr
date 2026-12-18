import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question10018006 extends StatelessWidget {
  const Question10018006({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        final editButton = IconButton(
          onPressed: () {
            PopupHandler.showPopup(context, 'TEXTFIELDPOPUP', (newValue) {
              que.subQuestionWrappers[1].updateTextFieldValue(0, newValue);
            });
          },
          icon: const Icon(Icons.edit_outlined),
          color: AppColors.primaryAppLightColor,
        );
        if (que.question.id == 360610003) {
          return _buildVisitNoteLayout(context, que, editButton);
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: StaticCheckBoxWidget(
                      subQuestionWrapper: que.subQuestionWrappers[0]),
                ),
                const SizedBox(
                  width: 60,
                )
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: StaticTextFieldWidget(
                      subQuestionWrapper: que.subQuestionWrappers[1]),
                ),
                editButton,
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: StaticDateFieldWidget(
                      subQuestionWrapper: que.subQuestionWrappers[2]),
                ),
                SizedBox(
                  width: Responsive.isMobile(context) ? 0 : 40,
                )
              ],
            ),
            customHeight(20.h),
            Responsive.isMobile(context)
                ? Column(
                    children: [
                      StaticCheckBoxWidget(
                          subQuestionWrapper: que.subQuestionWrappers[3]),
                      StaticTextFieldWidget(
                          subQuestionWrapper: que.subQuestionWrappers[4])
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: StaticCheckBoxWidget(
                            subQuestionWrapper: que.subQuestionWrappers[3]),
                      ),
                      Expanded(
                        flex: 6,
                        child: StaticTextFieldWidget(
                            subQuestionWrapper: que.subQuestionWrappers[4]),
                      ),
                    ],
                  ),
          ],
        );
      }),
    );
  }

  Widget _buildVisitNoteLayout(
      BuildContext context, QuestionWrapper question, Widget editButton) {
    final groups = question.subQuestionWrappers;
    final na = StaticCheckBoxWidget(subQuestionWrapper: groups[0]);
    final type = StaticTextFieldWidget(subQuestionWrapper: groups[1]);
    final date = groups[2];
    final dateOption = date.subQuestion.options.first;
    final placement = StaticCheckBoxWidget(subQuestionWrapper: groups[3]);
    final residual = StaticTextFieldWidget(subQuestionWrapper: groups[4]);

    Widget line(List<Widget> children, {double spacing = 0}) => Wrap(
          spacing: spacing,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        line([
          na.getTitleWidget(context, groups[0].subQuestion),
          ...na.getWidget(context, subQuestionWrapper: groups[0]),
        ], spacing: 12),
        line([
          SizedBox(
            width: 116,
            child: type.getTitleWidget(context, groups[1].subQuestion),
          ),
          SizedBox(
            width: 274,
            child: Row(
              children: [
                Expanded(
                    child: type.getOptionsWidgets(context, groups[1]).single),
                editButton,
              ],
            ),
          ),
        ]),
        line([
          SizedBox(
            width: 116,
            child: Html(
              data: dateOption.label,
              shrinkWrap: true,
              style: FormBuilderTextStyle.htmlTextStyle(false),
            ),
          ),
          SizedBox(
            width: 196,
            child: StaticDateFieldElement(
              initialDate: DateTime.tryParse(dateOption.value),
              onDateChange: (value) => date.updateTextFieldValue(
                  dateOption.index, value.toIso8601String()),
            ),
          ),
        ]),
        line([
          SizedBox(
            width: 206,
            child: placement
                .getWidget(context, subQuestionWrapper: groups[3])
                .single,
          ),
          line([
            SizedBox(
              width: 133,
              child: residual.getTitleWidget(context, groups[4].subQuestion),
            ),
            SizedBox(
              width: 220,
              child: residual.getOptionsWidgets(context, groups[4]).single,
            ),
          ]),
        ]),
      ],
    );
  }
}
