import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';

class DynamicTextFieldSection extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const DynamicTextFieldSection({
    super.key,
    required this.questionWrapper,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (BuildContext context, questionWrapper, Widget? child) {
          final question = questionWrapper.question;
          final isSummaryText =
              question.id == 360615002 || question.id == 360615004;
          final isSpeechTherapyPatientPriority = question.id == 390646002;
          final textAreaLines = switch (question.id) {
            370621001 || 370626001 || 380637001 || 380642001 => 11,
            370626003 => 5,
            380642003 => 6,
            390647001 || 390651001 => 13,
            390651003 => 8,
            _ => isSummaryText ? 14 : 4,
          };
          final options = question.options;
          return Column(
            children: options!.map((option) {
              return Padding(
                padding: switch (question.id) {
                  370621001 || 380637001 =>
                    const EdgeInsets.only(left: 8, top: 10),
                  370626001 || 370626003 || 380642001 || 380642003 =>
                    const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  390646002 => const EdgeInsets.fromLTRB(8, 12, 8, 0),
                  390647001 || 390651001 || 390651003 =>
                    const EdgeInsets.fromLTRB(8, 16, 8, 0),
                  _ => const EdgeInsets.symmetric(horizontal: 4),
                },
                child: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if(option.label.isNotEmpty)
                      Flexible(
                        child: Html(
                          data: option.label,
                          style: FormBuilderTextStyle.htmlTextStyle(false),
                        ),
                      ),
                      TextField(
                        controller: option.textEditingController,
                        maxLines: question.answerType == AnswerType.textArea
                            ? textAreaLines
                            : null,
                        onChanged: (value) {
                          updateTextFieldValue(
                              option.index, value, questionWrapper);
                        },
                        onTapOutside: (_) {
                          FocusScope.of(context).unfocus();
                        },
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: switch (question.id) {
                            370626001 || 380642001 =>
                              const EdgeInsets.fromLTRB(10, 15, 10, 5),
                            370626003 || 380642003 =>
                              const EdgeInsets.fromLTRB(10, 15, 10, 12),
                            _ when isSpeechTherapyPatientPriority =>
                              const EdgeInsets.fromLTRB(16, 10, 16, 28),
                            _ => EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical:
                                      Responsive.isDesktop(context) ? 10 : 15,
                                ),
                          },

                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(5.r),
                            borderSide: const BorderSide(
                                color: AppColors.textFieldBorderColor,
                                width: 1),
                          ),
                          // floatingLabelStyle: floatingLabelStyle,
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5.r),
                              borderSide: const BorderSide(
                                  color: AppColors.textFieldBorderColor,
                                  width: 1)),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5.r),
                              borderSide: const BorderSide(
                                  color: AppColors.textFieldBorderColor,
                                  width: 1)),
                          errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5.r),
                              borderSide: const BorderSide(
                                color: AppColors.redColor,
                              )),
                          disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5.r),
                              borderSide: const BorderSide(
                                  color: AppColors.textFieldBorderColor,
                                  width: 0)),
                          fillColor: Colors.white,
                          filled: true,
                          hintStyle: FormBuilderTextStyle.normal10style
                              .copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.hintGreyColor),
                          hintText: "Enter Text",
                          enabled: true,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  void updateTextFieldValue(
      int optionIndex, String value, QuestionWrapper wrapper) {
    wrapper.updateTextFieldValue(optionIndex, value);
  }
}
