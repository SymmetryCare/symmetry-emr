import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dyamic_upload_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_action_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_button_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_checkbox_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_date_field_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_option_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_radio_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dynamic_text_field_section.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';


class DynamicQuestion extends StatelessWidget {
  final QuestionWrapper questionWrapper;
  final Color? highlightColor;

  const DynamicQuestion({
    super.key,
    required this.questionWrapper,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    bool isDesktop = Responsive.isDesktop(context);

    final question = questionWrapper.question;
    final type = question.answerType!;
    final isRnAssessmentDate = question.id == 10003006;
    final isTransferAssessmentDate = question.id == 50141004;
    final isTransferSummaryDate = question.id == 50145004;
    final isTransferAdministrative =
        question.id >= 50141003 && question.id <= 50141006;
    final isTransferLeftCard = isTransferAdministrative && question.id <= 50141004;
    final isRnMaritalStatus = question.id == 10005001;
    final isRnVitalsBmi = question.id == 10008004;
    final isRnSelfMonitoring = question.id == 10008002;
    final isInfusionComments = question.id == 360613005;
    final isIncidentFollowUp = question.id == 681120001;
    final isGenerateSummary = question.id == 360615001;
    final isDmeEquipment = question.id == 701124004 || question.id == 701124005;
    final cardPadding = switch (question.id) {
      50141003 || 50141004 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      50141005 || 50141006 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      50145004 => const EdgeInsets.fromLTRB(24, 18, 24, 24),
      681120001 => EdgeInsets.fromLTRB(24, 16, isDesktop ? 76 : 24, 24),
      661110008 => const EdgeInsets.fromLTRB(16, 14, 38, 20),
      661110011 => const EdgeInsets.fromLTRB(26, 14, 38, 20),
      360615001 => EdgeInsets.zero,
      360615002 || 360615004 => const EdgeInsets.fromLTRB(24, 14, 40, 20),
      360613005 => const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      360618001 || 140436001 =>
        const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      701124002 || 701124004 || 701124005 =>
        const EdgeInsets.fromLTRB(20, 14, 24, 16),
      _ => EdgeInsets.symmetric(
          horizontal: isRnAssessmentDate ||
                  isRnMaritalStatus ||
                  isRnVitalsBmi ||
                  isRnSelfMonitoring
              ? 24
              : 10.w,
          vertical: isDesktop ? 10.h : 20.h,
        ),
    };
    //If It is not desktop then don't show option along side title.
    bool isScrollAxisHorizontal =
        !isDesktop ? false : question.scrollAxis == OptionsAlignment.horizontal;
    if (type == AnswerType.checkbox || type == AnswerType.radio) {
      isScrollAxisHorizontal = false;
    }

    final card = (!isDesktop &&
            type == AnswerType.info &&
            (question.title?.trim().isEmpty ?? true) &&
            (question.description?.trim().isEmpty ?? true))
        ? const SizedBox()
        : Padding(
            padding: isDesktop && isTransferAdministrative
                ? EdgeInsetsDirectional.fromSTEB(
                    isTransferLeftCard ? 10.w : 10,
                    18,
                    isTransferLeftCard ? 10 : 10.w,
                    18,
                  )
                : EdgeInsets.symmetric(
                    horizontal: 10.w, vertical: isDesktop ? 10.h : 0),
            child: Column(
              children: [
                Material(
                  type: isGenerateSummary
                      ? MaterialType.transparency
                      : MaterialType.canvas,
                  borderRadius: isDesktop
                      ? BorderRadius.all(Radius.circular(12.r))
                      : null,
                  elevation: !question.drawBox! ||
                          type == AnswerType.info ||
                          type == AnswerType.actionButton ||
                          !isDesktop
                      ? 0
                      : 4,
                  child: ChangeNotifierProvider<QuestionWrapper>.value(
                    value: questionWrapper,
                    child: Selector<QuestionWrapper, bool>(
                      builder: (BuildContext context, bool isAnswered,
                          Widget? child) {
                        return Container(
                          decoration: BoxDecoration(
                            color: isGenerateSummary
                                ? Colors.transparent
                                : highlightColor ??
                                    (isAnswered || isTransferAssessmentDate
                                        ? AppColors.cardBackGColor
                                        : Colors.white),
                            borderRadius: isDesktop
                                ? BorderRadius.all(Radius.circular(12.r))
                                : null,
                          ),
                          padding:
                              question.drawBox! ? cardPadding : EdgeInsets.zero,
                          child: child,
                        );
                      },
                      selector: (BuildContext context,
                              QuestionWrapper questionWrapper) =>
                          questionWrapper.isAnswered,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isGenerateSummary)
                            SizedBox(
                              height: 64,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: getWidgetByAnswerType(type),
                              ),
                            )
                          else if (isRnAssessmentDate || isTransferAssessmentDate)
                            _buildAssessmentDate(
                                compact: isTransferAssessmentDate)
                          else if (isRnMaritalStatus)
                            _buildMaritalStatus()
                          else if (isRnVitalsBmi)
                            Row(
                              children: [
                                SizedBox(
                                  width: 72,
                                  child: TitleDescription(
                                    code: question.code,
                                    title: question.title,
                                    description: question.description,
                                    flags: question.flags,
                                  ),
                                ),
                                Flexible(
                                  child: SizedBox(
                                    width: 148,
                                    child: getWidgetByAnswerType(type),
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            TitleDescription(
                              code: question.code,
                              title: question.title,
                              description: question.description,
                              flags: question.flags,
                              options:
                                  isScrollAxisHorizontal &&
                                          !isInfusionComments &&
                                          !isDmeEquipment &&
                                          !isTransferSummaryDate &&
                                          !isIncidentFollowUp
                                      ? getWidgetByAnswerType(type)
                                      : null,
                              questionLookupEnabled:
                                  question.questionLookupEnabled ?? false,
                            ),
                            if (isInfusionComments)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: 334,
                                  child: getWidgetByAnswerType(type),
                                ),
                              )
                            else if (isDmeEquipment)
                              FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: .91,
                                child: getWidgetByAnswerType(type),
                              )
                            else if (isTransferSummaryDate)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: SizedBox(
                                    width: 172,
                                    child: getWidgetByAnswerType(type),
                                  ),
                                ),
                              )
                            else if (isIncidentFollowUp)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: getWidgetByAnswerType(type),
                              )
                            else if (!isScrollAxisHorizontal)
                              getWidgetByAnswerType(type),
                          ],
                          if (question.notice.isNotEmpty)
                            Html(
                              data: question.notice,
                              style: FormBuilderTextStyle.htmlTextStyle(false),
                            )
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isDesktop)
                  Divider(
                    height: 2.h,
                    thickness: 2,
                    color: AppColors.dividerColor,
                  )
              ],
            ),
          );
    return isDesktop && isIncidentFollowUp
        ? Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: .5, child: card),
          )
        : card;
  }

  Widget _buildAssessmentDate({bool compact = false}) {
    final question = questionWrapper.question;
    final label = TitleDescription(
      code: question.code,
      title: question.title,
      description: question.description,
      flags: question.flags,
      questionLookupEnabled: question.questionLookupEnabled ?? false,
    );
    final dateField = DynamicDateFieldSection(questionWrapper: questionWrapper);
    if (compact) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: [
          SizedBox(width: 300, child: label),
          SizedBox(width: 164, child: dateField),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [label, dateField],
          );
        }
        return Row(
          children: [
            Expanded(flex: 5, child: label),
            const SizedBox(width: 8),
            Expanded(flex: 6, child: dateField),
          ],
        );
      },
    );
  }

  Widget _buildMaritalStatus() {
    final question = questionWrapper.question;
    final label = TitleDescription(
      title: question.title,
      code: question.code,
      description: question.description,
      flags: question.flags,
    );
    final options = DynamicRadioSection(questionWrapper: questionWrapper);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 430) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [label, options],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 118, child: label),
            Expanded(child: options),
          ],
        );
      },
    );
  }

  // Widget getQuestionTitleBar(BuildContext context, QuestionDataModel question,
  //     bool isScrollAxisHorizontal, AnswerType type) {
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.start,
  //     crossAxisAlignment: CrossAxisAlignment.center,
  //     children: [
  //       if (question.code != null && question.code!.isNotEmpty)
  //         InkWell(
  //             hoverColor: Colors.transparent,
  //             splashColor: Colors.transparent,
  //             highlightColor: Colors.transparent,
  //             onTap: () {
  //               PopupHandler.showQuestionCodePopup(context, question.code!);
  //             },
  //             child: StyledText(
  //               text: "(${question.code})",
  //               style: Theme.of(context).textTheme.bodyMedium!.copyWith(
  //                   color: const Color(0xffFF0000),
  //                   fontWeight: FontWeight.bold),
  //               tags: {
  //                 'u': StyledTextTag(
  //                     style: Theme.of(context).textTheme.bodyMedium!.copyWith(
  //                         decoration: TextDecoration.underline,
  //                         color: const Color(0xffFF0000),
  //                         fontWeight: FontWeight.bold)),
  //               },
  //             )),
  //       Expanded(
  //         child: Row(
  //           children: [
  //             if (question.title != null && question.title!.isNotEmpty)
  //               Expanded(
  //                 child: Html(
  //                   data: question.title,
  //                   shrinkWrap:
  //                       question.answerType == AnswerType.info ? false : true,
  //                   style: FormBuilderTextStyle.htmlTextStyle(false),
  //                 ),
  //               ),
  //             if (isScrollAxisHorizontal)
  //               Expanded(child: getWidgetByAnswerType(type)),
  //             if (question.flags.isNotEmpty)
  //               FlagOverlayWidget(flagList: question.flags)
  //           ],
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget getWidgetByAnswerType(AnswerType type) {
    return type == AnswerType.option
        ? DynamicOptionSection(
            questionWrapper: questionWrapper,
          )
        : type == AnswerType.button
            ? DynamicButtonSection(
                questionWrapper: questionWrapper,
              )
            : type == AnswerType.checkbox
                ? DynamicCheckBoxSection(
                    questionWrapper: questionWrapper,
                  )
                : type == AnswerType.radio
                    ? DynamicRadioSection(
                        questionWrapper: questionWrapper,
                      )
                    : type == AnswerType.textBox || type == AnswerType.textArea
                        ? DynamicTextFieldSection(
                            questionWrapper: questionWrapper,
                          )
                        : type == AnswerType.date
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: DynamicDateFieldSection(
                                  questionWrapper: questionWrapper,
                                ),
                              )
                            : type == AnswerType.actionButton
                                ? Align(
                                    alignment: Alignment.centerLeft,
                                    child: DynamicActionButton(
                                      questionWrapper: questionWrapper,
                                    ),
                                  )
                                : type == AnswerType.upload
                                    ? DynamicUploadSection(
                                        questionWrapper: questionWrapper)
                                    : const SizedBox(
                                        height: 1,
                                      );
  }
}

// Responsive(
//   tablet: Column(
//     crossAxisAlignment: CrossAxisAlignment.start,
//     children: [
//       if (question.title != null && question.title!.isNotEmpty)
//         Html(
//           data: question.title,
//           shrinkWrap:
//               question.answerType == AnswerType.info ? false : true,
//           style: FormBuilderTextStyle.htmlTextStyle(false),
//         ),
//       if (isScrollAxisHorizontal) getWidgetByAnswerType(type),
//       if (question.flags.isNotEmpty)
//         FlagOverlayWidget(flagList: question.flags)
//     ],
//   ),
//   desktop: Expanded(
//     child: Row(
//       children: [
//         if (question.title != null && question.title!.isNotEmpty)
//           Expanded(
//             child: Html(
//               data: question.title,
//               shrinkWrap:
//                   question.answerType == AnswerType.info ? false : true,
//               style: FormBuilderTextStyle.htmlTextStyle(false),
//             ),
//           ),
//         if (isScrollAxisHorizontal)
//           Expanded(child: getWidgetByAnswerType(type)),
//         if (question.flags.isNotEmpty)
//           FlagOverlayWidget(flagList: question.flags)
//       ],
//     ),
//   ),
// )
// // Expanded(
//   child: Html(
//     data: question.title,
//   ),
// ),
