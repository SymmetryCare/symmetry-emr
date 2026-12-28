import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/static_decoration.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

class Question470759003 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question470759003({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (BuildContext context, value, Widget? child) {
          final subQuestionWrappers = questionWrapper.subQuestionWrappers;
          final options = subQuestionWrappers
              .map((wrapper) => wrapper.subQuestion.options.first)
              .toList();
          if (questionWrapper.question.id == 470759003) {
            final type = subQuestionWrappers[0];
            final residual = subQuestionWrappers[3];
            final notApplicable = _getCheckbox(
              subQuestionWrappers[1], options[0], (_) {
                type.clearTextFieldAt(options[0].index);
                questionWrapper.forceNotify();
              },
            );
            final placement = _getCheckbox(
              subQuestionWrappers[2], options[0],
              (_) => questionWrapper.forceNotify(),
            );
            final residualField = _recertField(
              residual.subQuestion.title,
              _getTextFieldWidget(context, residual, options[3],
                  (_, __) => questionWrapper.forceNotify()),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                _recertField(
                  type.subQuestion.title,
                  _getTextFieldWidget(context, type, options[0], (_, __) {
                    options[1].selected = false;
                    questionWrapper.forceNotify();
                  }),
                  notApplicable,
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                    if (constraints.maxWidth < 510 * scale) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [placement, residualField],
                      );
                    }
                    return Row(
                      spacing: 12,
                      children: [
                        SizedBox(width: 174 * scale, child: placement),
                        Expanded(child: residualField),
                      ],
                    );
                  },
                ),
              ],
            );
          }
          return isMobile
              ? Column(
            spacing: 5,
            crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _getCheckbox(
                        subQuestionWrappers[1], options[0], (value) {
                      subQuestionWrappers[0]
                          .clearTextFieldAt(options[0].index);
                      questionWrapper.forceNotify();
                    }),
                    _getLabelWidget(
                        subQuestionWrappers[0].subQuestion.title),
                    Row(
                      children: [
                        Expanded(
                          child: _getTextFieldWidget(
                            context,
                            subQuestionWrappers[0],
                            options[0],
                            (index, value) {
                              options[1].selected = false;
                              questionWrapper.forceNotify();
                            },
                          ),
                        ),
                      ],
                    ),

                    sbh(10),
                    _getCheckbox(
                      subQuestionWrappers[2],
                      options[0],
                          (_) {
                        questionWrapper.forceNotify();
                      },
                    ),
                    _getLabelWidget(
                        subQuestionWrappers[3].subQuestion.title),
                    _getTextFieldWidget(
                      context,
                      subQuestionWrappers[3],
                      options[3],
                          (index, value) {
                        questionWrapper.forceNotify();
                      },
                    ),
                  ],
                )
              : Column(
                  spacing: 10.h,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        _getLabelWidget(
                            subQuestionWrappers[0].subQuestion.title),
                        Expanded(
                          flex: 4,
                          child: _getTextFieldWidget(
                              context, subQuestionWrappers[0], options[0],
                              (index, value) {
                            options[1].selected = false;
                            questionWrapper.forceNotify();
                          }),
                        ),
                        Expanded(
                          flex: 6,
                          child: _getCheckbox(
                              subQuestionWrappers[1], options[0], (value) {
                            subQuestionWrappers[0]
                                .clearTextFieldAt(options[0].index);
                            questionWrapper.forceNotify();
                          }),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          flex: 6,
                          child: _getCheckbox(
                            subQuestionWrappers[2],
                            options[0],
                            (_) {
                              questionWrapper.forceNotify();
                            },
                          ),
                        ),
                        _getLabelWidget(
                            subQuestionWrappers[3].subQuestion.title),
                        Expanded(
                          flex: 4,
                          child: _getTextFieldWidget(
                            context,
                            subQuestionWrappers[3],
                            options[3],
                            (index, value) {
                              questionWrapper.forceNotify();
                            },
                          ),
                        ),
                      ],
                    )
                  ],
                );
        },
      ),
    );
  }

  Widget _recertField(String label, Widget field, [Widget? trailing]) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = _getLabelWidget(label);
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth >= (trailing == null ? 320 : 365) * scale) {
          return Row(
            spacing: 12,
            children: [
              SizedBox(width: 120 * scale, child: title),
              Expanded(child: field),
              if (trailing != null) trailing,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [title, field, if (trailing != null) trailing],
        );
      },
    );
  }

  Widget _getCheckbox(SubQuestionWrapper subQuestionWrapper,
      StaticOptionModel option, Function(bool value) onChange) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: option.index,
      isEnabled: true,
      onChange: onChange,
    );
  }

  Widget _getTextFieldWidget(
      BuildContext context,
      SubQuestionWrapper subQuestionWrapper,
      StaticOptionModel option,
      Function(int index, String newValue) onUpdate) {
    return Row(
      children: [
        Expanded(
          child: StaticTextFieldElement(
            option: option,
            subQuestion: subQuestionWrapper.subQuestion,
            onUpdate: (int index, String value) {
              subQuestionWrapper.updateTextFieldValue(option.index, value);
              onUpdate(index, value);
            },
          ),
        ),
        _getIconButton(context, subQuestionWrapper, option.index),
      ],
    );
  }

  Widget _getLabelWidget(String label) {
    return Text(
      label,
      style: FormBuilderTextStyle.normal10style,
    );
  }

  Widget _getIconButton(BuildContext context,
      SubQuestionWrapper subQuestionWrapper, int optionIndex) {
    return IconButton(
      onPressed: () {
        PopupHandler.showPopup(context, "TEXTFIELDPOPUP", (newValue) {
          subQuestionWrapper.updateTextFieldValue(optionIndex, newValue);
        });
      },
      icon: const Icon(Icons.edit_outlined),
      color: AppColors.primaryAppLightColor,
    );
  }
}
