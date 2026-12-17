import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';

class Question10013002 extends StatelessWidget {
  const Question10013002({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    final isTablet = Responsive.isTablet(context);
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        var subQuestionWrappers = que.subQuestionWrappers;
        if (que.question.id == 10013002) {
          return _buildRnScoreCard(context, subQuestionWrappers);
        }
        return isMobile
            ? Column(
                children: [
                  _getEnterScoreWidget(subQuestionWrappers[0]),
                  sbh(10),
                  _getAdditionalDetailsWidget(context, subQuestionWrappers[2]),
                  customHeight(20.h),
                  _getScoreNoticeWidget(subQuestionWrappers[1]),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: isTablet ? 1 : 2,
                    child: Column(
                      children: [
                        _getEnterScoreWidget(subQuestionWrappers[0]),
                        customHeight(20.h),
                        _getScoreNoticeWidget(subQuestionWrappers[1]),
                      ],
                    ),
                  ),
                  customWidth(isTablet ? 50 : 100),
                  Expanded(
                    child: _getAdditionalDetailsWidget(
                        context, subQuestionWrappers[2]),
                  )
                ],
              );
      }),
    );
  }

  Widget _buildRnScoreCard(
    BuildContext context,
    List<SubQuestionWrapper> questions,
  ) {
    final score = questions[0];
    final details = questions[2];
    final detailsStyle = FormBuilderTextStyle.enableDisableHtmlStyle(true);
    detailsStyle['body']!.margin = Margins.zero;

    return LayoutBuilder(
      builder: (context, constraints) {
        const preferredFieldWidth = 276.0;
        const editWidth = 48.0;
        final availableFieldWidth = constraints.maxWidth - editWidth;
        final fieldWidth =
            availableFieldWidth.clamp(0.0, preferredFieldWidth).toDouble();
        final scoreControl = Wrap(
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 106,
              child: Html(
                data: score.subQuestion.title,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(true),
              ),
            ),
            SizedBox(width: fieldWidth, child: _field(score)),
          ],
        );
        final detailsControl = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: fieldWidth,
                  child: Html(
                      data: details.subQuestion.title, style: detailsStyle),
                ),
                _editDetailsButton(context, details),
              ],
            ),
            SizedBox(width: fieldWidth, child: _field(details)),
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 22,
          children: [
            if (constraints.maxWidth >= 730)
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [scoreControl, const Spacer(), detailsControl],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [scoreControl, detailsControl],
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 730),
              child: _getScoreNoticeWidget(questions[1]),
            ),
          ],
        );
      },
    );
  }

  Widget _field(SubQuestionWrapper wrapper) => StaticTextFieldElement(
        option: wrapper.subQuestion.options[0],
        subQuestion: wrapper.subQuestion,
        onUpdate: wrapper.updateTextFieldValue,
      );

  Widget _getAdditionalDetailsWidget(
      BuildContext context, SubQuestionWrapper subQuestionWrapper) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: StaticTextFieldWidget(subQuestionWrapper: subQuestionWrapper),
        ),
        customWidth(10.w),
        _editDetailsButton(context, subQuestionWrapper),
      ],
    );
  }

  Widget _editDetailsButton(
    BuildContext context,
    SubQuestionWrapper subQuestionWrapper,
  ) {
    return IconButton(
      onPressed: () {
        PopupHandler.showPopup(context, 'EDITPOPUP', (newValue) {
          subQuestionWrapper.updateTextFieldValue(0, newValue);
          subQuestionWrapper
              .subQuestion.options[0].textEditingController!.text = newValue;
        }, title: subQuestionWrapper.subQuestion.title);
      },
      icon: const Icon(Icons.edit_outlined),
      color: AppColors.primaryAppLightColor,
    );
  }

  Widget _getScoreNoticeWidget(SubQuestionWrapper subQuestionWrapper) {
    return Html(
      data: subQuestionWrapper.subQuestion.title,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  Widget _getEnterScoreWidget(SubQuestionWrapper subQuestionWrapper) {
    return StaticTextFieldWidget(subQuestionWrapper: subQuestionWrapper);
  }
}
