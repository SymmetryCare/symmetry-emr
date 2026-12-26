import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/dyamic_upload_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_upload_element.dart';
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
    if (const {47, 55}.contains(questionWrapper.question.id ~/ 10000000)) {
      return LayoutBuilder(
        builder: (context, constraints) => _buildCard(
          context,
          narrowCard: constraints.maxWidth < 420,
        ),
      );
    }
    return _buildCard(context);
  }

  Widget _buildCard(BuildContext context, {bool narrowCard = false}) {
    bool isDesktop = Responsive.isDesktop(context);

    final question = questionWrapper.question;
    if (question.id == 390650002) return const SizedBox.shrink();
    final type = question.answerType!;
    final isRnAssessmentDate = question.id == 10003006;
    final isRnDischargeAssessmentDate = question.id == 140419003;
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
    final hasTransparentCard = isGenerateSummary || question.id == 300549001;
    final isPhysicalTherapySubjective =
        question.id == 370621001 || question.id == 370621002;
    final isSpeechPain = question.id >= 390648001 && question.id <= 390648011;
    final speechPainLabelWidth = switch (question.id) {
      390648006 || 390648008 => 128.0,
      390648007 => 120.0,
      390648009 => 146.0,
      390648010 => 190.0,
      _ => null,
    };
    final isSpeechPainText =
        question.id == 390648006 || question.id == 390648007;
    final isSpeechSelfMonitoring = question.id == 390649002;
    final isDmeEquipment = question.id == 701124004 || question.id == 701124005;
    final cardPadding = switch (question.id) {
      50141003 || 50141004 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      50141005 || 50141006 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      50145004 => const EdgeInsets.fromLTRB(24, 18, 24, 24),
      140419003 => EdgeInsets.symmetric(
          horizontal: 10.w, vertical: isDesktop ? 23 : 20.h),
      681120001 => EdgeInsets.fromLTRB(24, 16, isDesktop ? 76 : 24, 24),
      661110008 => const EdgeInsets.fromLTRB(16, 14, 38, 20),
      661110011 => const EdgeInsets.fromLTRB(26, 14, 38, 20),
      360615001 => EdgeInsets.zero,
      360615002 || 360615004 => const EdgeInsets.fromLTRB(24, 14, 40, 20),
      360613005 => const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      360618001 || 140436001 =>
        const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      370619001 => const EdgeInsets.fromLTRB(6, 14, 14, 34),
      _ when DynamicUploadElement.usesCompactPatientSignatureLayout(
          context, question.id) =>
        const EdgeInsets.fromLTRB(6, 4, 14, 13),
      370621001 || 380637001 =>
        EdgeInsets.fromLTRB(17, 19, isDesktop ? 56 : 25, 25),
      370621002 || 380637002 => const EdgeInsets.fromLTRB(10, 10, 18, 14),
      370626001 || 380642001 => EdgeInsets.fromLTRB(10.w, 13, 10.w, 24),
      370626003 => EdgeInsets.fromLTRB(10.w, 11, 10.w, 38),
      380642003 => EdgeInsets.fromLTRB(10.w, 11, 10.w, 20),
      390645001 => const EdgeInsets.fromLTRB(8, 12, 16, 14),
      390646001 => const EdgeInsets.fromLTRB(20, 12, 24, 16),
      390646002 => const EdgeInsets.fromLTRB(20, 12, 26, 24),
      390647001 || 390651001 => const EdgeInsets.fromLTRB(20, 16, 56, 28),
      390647002 => const EdgeInsets.fromLTRB(12, 10, 24, 22),
      390648006 || 390648007 => const EdgeInsets.fromLTRB(14, 16, 24, 16),
      390649002 => const EdgeInsets.fromLTRB(15, 10, 20, 10),
      390651003 => const EdgeInsets.fromLTRB(20, 16, 52, 24),
      _ when isSpeechPain => const EdgeInsets.fromLTRB(14, 10, 28, 16),
      701124002 || 701124004 || 701124005 =>
        const EdgeInsets.fromLTRB(20, 14, 24, 16),
      _ when narrowCard =>
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
            padding: narrowCard
                ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                : isDesktop && isTransferAdministrative
                ? EdgeInsetsDirectional.fromSTEB(
                    isTransferLeftCard ? 10.w : 10,
                    18,
                    isTransferLeftCard ? 10 : 10.w,
                    18,
                  )
                : isDesktop && isSpeechPain
                ? EdgeInsets.symmetric(horizontal: 10.w, vertical: 18)
                : EdgeInsets.symmetric(
                    horizontal: isDesktop && isPhysicalTherapySubjective
                        ? 8
                        : 10.w,
                    vertical: isDesktop ? 10.h : 0),
            child: Column(
              children: [
                Material(
                  type: hasTransparentCard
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
                            color: hasTransparentCard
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
                          else if (isRnDischargeAssessmentDate)
                            _buildAssessmentDate(labelWidth: 258, dateWidth: 152)
                          else if (isRnAssessmentDate || isTransferAssessmentDate)
                            _buildAssessmentDate(
                                labelWidth: isTransferAssessmentDate ? 300 : null)
                          else if (isRnMaritalStatus)
                            _buildMaritalStatus()
                          else if (isSpeechSelfMonitoring)
                            _buildLabelledControlRow(
                              type,
                              246,
                              centerControls: true,
                            )
                          else if (speechPainLabelWidth != null)
                            _buildLabelledControlRow(
                              type,
                              speechPainLabelWidth,
                              fieldWidth: isSpeechPainText ? 332 : null,
                            )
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

  Widget _buildLabelledControlRow(
    AnswerType type,
    double labelWidth, {
    double? fieldWidth,
    bool centerControls = false,
  }) {
    final question = questionWrapper.question;
    final label = TitleDescription(
      code: question.code,
      title: question.title,
      description: question.description,
      flags: question.flags,
      questionLookupEnabled: question.questionLookupEnabled ?? false,
    );
    final field = getWidgetByAnswerType(type);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < labelWidth + (fieldWidth ?? 375)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, SizedBox(width: fieldWidth, child: field)],
          );
        }
        return Row(
          crossAxisAlignment: fieldWidth != null || centerControls
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            SizedBox(width: labelWidth, child: label),
            if (fieldWidth == null)
              Expanded(child: field)
            else
              SizedBox(width: fieldWidth, child: field),
          ],
        );
      },
    );
  }

  Widget _buildAssessmentDate({double? labelWidth, double dateWidth = 164}) {
    final question = questionWrapper.question;
    final label = TitleDescription(
      code: question.code,
      title: question.title,
      description: question.description,
      flags: question.flags,
      questionLookupEnabled: question.questionLookupEnabled ?? false,
    );
    final dateField = DynamicDateFieldSection(questionWrapper: questionWrapper);
    if (labelWidth != null) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: [
          SizedBox(width: labelWidth, child: label),
          SizedBox(width: dateWidth, child: dateField),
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
