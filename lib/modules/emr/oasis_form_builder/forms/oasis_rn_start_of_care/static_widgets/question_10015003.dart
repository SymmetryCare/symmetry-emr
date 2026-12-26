import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question10015003 extends StatelessWidget {
  const Question10015003({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;
  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    if (!isMobile && const {430697002, 470756002}.contains(queWrapper.question.id)) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            _build(stacked: constraints.maxWidth < 275),
      );
    }
    return _build(stacked: isMobile);
  }

  Widget _build({required bool stacked}) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (que.question.id == 360607002 && !stacked) {
          return _buildVisitNoteLayout(context, que.subQuestionWrappers);
        }
        return Column(
          children: [
            if (!stacked) Row(
              children: [
               _getPrefixLabel(),
                SizedBox(
                  width: 112,
                  child: _getTextField(que.subQuestionWrappers[0]),
                ),
                _getSuffixLabel(que.subQuestionWrappers[1]),
                Expanded(
                  child: _getCheckBox(que.subQuestionWrappers[2]),
                )
              ],
            ),
            if (stacked) Column(
              children: [
                Row(
                  children: [
                   _getPrefixLabel(),
                    Expanded(
                      child: _getTextField(que.subQuestionWrappers[0]),
                    ),
                    _getSuffixLabel(que.subQuestionWrappers[1]),
                  ],
                ),
               _getCheckBox(que.subQuestionWrappers[2]),
              ],
            ),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[3]),
            StaticCheckBoxWidget(subQuestionWrapper: que.subQuestionWrappers[4])
          ],
        );
      }),
    );
  }

  Widget _buildVisitNoteLayout(
      BuildContext context, List<SubQuestionWrapper> groups) {
    final na = StaticCheckBoxWidget(subQuestionWrapper: groups[2]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 56,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _getPrefixLabel(),
                Flexible(
                  child: SizedBox(width: 112, child: _getTextField(groups[0])),
                ),
                _getSuffixLabel(groups[1]),
              ],
            ),
            ...na.getWidget(context, subQuestionWrapper: groups[2]),
          ],
        ),
        StaticCheckBoxWidget(
          subQuestionWrapper: groups[3],
          firstElementWidthMultiplier: 1.25,
        ),
        StaticCheckBoxWidget(
          subQuestionWrapper: groups[4],
          firstElementWidthMultiplier: 1.25,
        ),
      ],
    );
  }

  Widget _getPrefixLabel(){
    return  Html(
      data: 'O2:',
      shrinkWrap: true,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  Widget _getSuffixLabel(SubQuestionWrapper subQuestionWrapper){
    return  Html(
      data: subQuestionWrapper.subQuestion.title,
      shrinkWrap: true,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  Widget _getCheckBox(SubQuestionWrapper subQuestionWrapper){
    return   StaticCheckBoxWidget(
        subQuestionWrapper: subQuestionWrapper);
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder:
            (BuildContext context, SubQuestionWrapper value, Widget? child) {
          return StaticTextFieldElement(
              option: subQuestionWrapper.subQuestion.options.first,
              subQuestion: subQuestionWrapper.subQuestion,
              onUpdate: (optionIndex, value) {
                subQuestionWrapper.updateTextFieldValue(optionIndex, value);
              });
        },
      ),
    );
  }
}
