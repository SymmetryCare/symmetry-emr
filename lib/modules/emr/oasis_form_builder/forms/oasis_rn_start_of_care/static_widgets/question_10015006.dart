import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question10015006 extends StatelessWidget {
  const Question10015006({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (que.question.id == 10015006) {
          return _buildRnTracheostomy(context, que.subQuestionWrappers);
        }
        final isSkilledNursingVisitNote = que.question.id == 360607004;
        final isMobile = Responsive.isMobile(context);
        final checkbox = que.subQuestionWrappers[0];
        final checkboxWidget =
            StaticCheckBoxWidget(subQuestionWrapper: checkbox);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSkilledNursingVisitNote)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  checkboxWidget.getTitleWidget(context, checkbox.subQuestion),
                  ...checkboxWidget.getWidget(context,
                      subQuestionWrapper: checkbox),
                ],
              )
            else
              checkboxWidget,
            if (isSkilledNursingVisitNote && isMobile) _label('Size, details:'),
            isMobile && !isSkilledNursingVisitNote
                ? Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Html(
                            data: 'Size, details:',
                            shrinkWrap: true,
                            style: FormBuilderTextStyle.htmlTextStyle(false),
                          ),
                          IconButton(
                            onPressed: () {
                              PopupHandler.showPopup(context, 'EDITPOPUP',
                                  (newValue) {
                                que.subQuestionWrappers[1]
                                    .updateTextFieldValue(0, newValue);
                                que
                                    .subQuestionWrappers[1]
                                    .subQuestion
                                    .options[0]
                                    .textEditingController!
                                    .text = newValue;
                              },
                                  title: que.subQuestionWrappers[1].subQuestion
                                      .title);
                            },
                            icon: const Icon(Icons.edit_outlined),
                            color: AppColors.primaryAppLightColor,
                          ),
                        ],
                      ),
                      _getTextField(
                        que.subQuestionWrappers[0],
                      )
                    ],
                  )
                : ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth:
                          isSkilledNursingVisitNote ? 300 : double.infinity,
                    ),
                    child: Row(
                      children: [
                        if (!isSkilledNursingVisitNote) customWidth(20.w),
                        Expanded(
                          child: _getTextField(
                            que.subQuestionWrappers[0],
                          ),
                        ),
                        customWidth(isSkilledNursingVisitNote ? 8 : 50.w),
                        InkWell(
                          onTap: () {
                            PopupHandler.showPopup(context, 'EDITPOPUP',
                                (newValue) {
                              que.subQuestionWrappers[1]
                                  .updateTextFieldValue(0, newValue);
                              que.subQuestionWrappers[1].subQuestion.options[0]
                                  .textEditingController!.text = newValue;
                            },
                                title: que
                                    .subQuestionWrappers[1].subQuestion.title);
                          },
                          child: isMobile && isSkilledNursingVisitNote
                              ? const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    color: AppColors.primaryAppLightColor,
                                  ),
                                )
                              : Image.asset(
                                  AppAsset.editIcon,
                                  width: isSkilledNursingVisitNote ? 26 : 20.w,
                                  height: isSkilledNursingVisitNote ? 26 : 20.h,
                                ),
                        )
                      ],
                    ),
                  ),
          ],
        );
      }),
    );
  }

  Widget _buildRnTracheostomy(
    BuildContext context,
    List<SubQuestionWrapper> groups,
  ) {
    final checkbox = groups[0];
    final details = groups[1];
    final label = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _label(checkbox.subQuestion.title),
        SubQuestionCheckbox(subQuestionWrapper: checkbox, optionIndex: 0),
      ],
    );
    final input = Row(
      children: [
        _label('Size, details:'),
        Expanded(child: _getTextField(checkbox)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: InkWell(
            onTap: () {
              PopupHandler.showPopup(context, 'EDITPOPUP', (newValue) {
                details.updateTextFieldValue(0, newValue);
                details.subQuestion.options[0].textEditingController!.text =
                    newValue;
              }, title: details.subQuestion.title);
            },
            child: Image.asset(AppAsset.editIcon, width: 24, height: 24),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [label, input],
          );
        }
        return Row(
          spacing: 8,
          children: [label, Expanded(child: input)],
        );
      },
    );
  }

  Widget _label(String text) => Html(
        data: text,
        shrinkWrap: true,
        style: FormBuilderTextStyle.htmlTextStyle(false),
      );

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
