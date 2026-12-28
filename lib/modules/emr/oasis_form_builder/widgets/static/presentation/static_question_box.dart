import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_dme_request_order/static_widgets/question_701124003.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_discharge_non_visit/static_widgets/question_140436002.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_discharge_non_visit/static_widgets/question_140437013.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_other_follow_up/static_widgets/question_530953006.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/full_static_question_repo.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_renderer.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/verbal_order_section.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:provider/provider.dart';


import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';


class StaticQuestionBox extends StatelessWidget {
  final String templetName;
  final QuestionWrapper questionWrapper;
  final Color? highlightColor;

  const StaticQuestionBox({
    super.key,
    required this.questionWrapper,
    required this.templetName,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final id = questionWrapper.question.id;
    if (const {47, 55}.contains(id ~/ 10000000) ||
        const {601096002, 601096003}.contains(id)) {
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
    final question = questionWrapper.question;
    final isCompactFlowsheet =
        Question530953006.usesCompactLayout(context, question.id);
    final isCarePlanTask = question.id >= 231145002 && question.id <= 231145008;
    final isDisciplineInstructions =
        DisciplineDischargeInstructions.questionIds.contains(question.id);
    final isDisciplineCoordination =
        question.id == Question140437013.transferSummaryId ||
            Question140437013.disciplineNonVisitIds.contains(question.id);
    final isDesktop = Responsive.isDesktop(context);
    final type = question.answerType;
    final isRnStartOfCareAdvanceDirectives = question.id == 10001005;
    final therapyCode = question.code;
    final inlineTherapyTitle = question.id == 10024002 &&
        therapyCode != null &&
        therapyCode.isNotEmpty &&
        question.flags.isEmpty &&
        (question.description ?? '').isEmpty;
    final title = inlineTherapyTitle
        ? Html(
            data: '<assessment-code></assessment-code> ${question.title ?? ''}',
            style: FormBuilderTextStyle.htmlTextStyle(false),
            extensions: [
              TagExtension.inline(
                tagsToExtend: const {'assessment-code'},
                child: WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: QuestionMarkupCode(
                    code: therapyCode,
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          )
        : TitleDescription(
            code: question.code,
            title: question.title,
            description: question.id == 10005002 ? null : question.description,
            flags: question.flags,
          );
    final cardPadding = switch (question.id) {
      _ when isDisciplineInstructions || isDisciplineCoordination =>
        const EdgeInsets.fromLTRB(24, 16, 24, 22),
      10001005 => const EdgeInsets.symmetric(horizontal: 19, vertical: 18),
      10001008 => const EdgeInsets.fromLTRB(26, 22, 26, 34),
      10004002 || 10004003 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      10005002 || 10005003 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      10006001 || 10006006 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      10008001 || 10008003 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      360604001 => const EdgeInsets.fromLTRB(22, 16, 24, 28),
      10013002 => const EdgeInsets.fromLTRB(24, 12, 24, 16),
      10015001 || 10015004 || 10015006 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      10016001 || 10016002 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      10018001 || 10018002 || 10018005 || 10018011 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      360610001 || 360610002 || 360610003 || 360610004 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      360613002 || 360613003 || 360613004 =>
        const EdgeInsets.fromLTRB(28, 18, 28, 24),
      360615003 => const EdgeInsets.symmetric(horizontal: 24),
      360617002 => const EdgeInsets.fromLTRB(30, 18, 30, 24),
      370625001 || 380641001 => const EdgeInsets.fromLTRB(16, 16, 16, 24),
      370626002 || 380642002 => EdgeInsets.symmetric(horizontal: 10.w, vertical: 1),
      _ when Question140436002.usesCompactVisitNoteLayout(
          context, question.id) =>
        EdgeInsets.fromLTRB(10, 10, 24, isDesktop ? 132 : 28),
      360618002 => EdgeInsets.fromLTRB(18, 16, 28, isDesktop ? 140 : 36),
      Question140436002.rnDischargeNonVisitId =>
        EdgeInsets.fromLTRB(16, 16, 28, isDesktop ? 124 : 36),
      761146002 => const EdgeInsets.fromLTRB(8, 18, 24, 28),
      701124001 => const EdgeInsets.fromLTRB(24, 27, 24, 29),
      701124003 => const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      731136005 => const EdgeInsets.fromLTRB(22, 8, 22, 18),
      390648002 => const EdgeInsets.fromLTRB(14, 10, 28, 16),
      390648003 => const EdgeInsets.fromLTRB(14, 10, 20, 16),
      390648011 => const EdgeInsets.fromLTRB(14, 10, 24, 22),
      390649001 => const EdgeInsets.fromLTRB(15, 12, 24, 24),
      390653002 => EdgeInsets.fromLTRB(10, 10, 24, isDesktop ? 156 : 28),
      50141001 || 50141002 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      681118001 || 681118002 || 681119001 || 681119002 =>
        const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      661110002 => const EdgeInsets.fromLTRB(28, 14, 28, 20),
      661110003 || 661110004 || 661110005 || 661110006 || 661110007 || 661110010 =>
        const EdgeInsets.fromLTRB(16, 14, 38, 20),
      230514001 => const EdgeInsets.fromLTRB(24, 12, 28, 30),
      230514002 => const EdgeInsets.fromLTRB(24, 12, 24, 14),
      _ when isCarePlanTask => const EdgeInsets.fromLTRB(20, 12, 20, 14),
      _ when Question140436002.disciplineNonVisitIds.contains(question.id) =>
        const EdgeInsets.fromLTRB(10, 22, 26, 34),
      10019002 || 10019003 || 10019005 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      10024002 || 10024003 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      601096002 || 601096003 =>
        EdgeInsets.symmetric(horizontal: narrowCard ? 12 : 20, vertical: 14),
      _ when narrowCard =>
        const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      _ => EdgeInsets.symmetric(
          horizontal: 10.w, vertical: isDesktop ? 10.h : 20.h),
    };
    final questionBox = Padding(
      padding: switch (question.id) {
        _ when narrowCard =>
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        _ when isCompactFlowsheet => EdgeInsets.fromLTRB(
            10.w + 18, isDesktop ? 10.h : 12, 10.w + 18, 10),
        390648002 || 390648003 || 390648011 when isDesktop =>
          EdgeInsets.symmetric(horizontal: 10.w, vertical: 18),
        50141001 || 50141002 when isDesktop =>
          EdgeInsetsDirectional.fromSTEB(10.w, 18, 10, 18),
        230514001 when isDesktop =>
          EdgeInsetsDirectional.fromSTEB(10.w, 10.h, 10, 10.h),
        230514002 when isDesktop =>
          EdgeInsetsDirectional.fromSTEB(10, 10.h, 10.w, 10.h),
        _ => EdgeInsets.symmetric(
            horizontal: 10.w,
            vertical: isDesktop ? (isCarePlanTask ? 9 : 10.h) : 0,
          ),
      },
      child: Column(
        crossAxisAlignment: isCompactFlowsheet
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Material(
            borderRadius:
                isDesktop ? BorderRadius.all(Radius.circular(12.r)) : null,
            elevation: !question.drawBox! ||
                    type == AnswerType.info ||
                    type == AnswerType.actionButton ||
                    !isDesktop
                ? 0
                : 4,
            child: ChangeNotifierProvider.value(
              value: questionWrapper,
              child: Selector<QuestionWrapper, bool>(
                builder:
                    (BuildContext context, bool isAnswered, Widget? child) {
                  return Container(
                    constraints: switch (question.id) {
                      360615003 => const BoxConstraints(minHeight: 64),
                      _ when isCompactFlowsheet =>
                        const BoxConstraints.tightFor(width: 156),
                      _ => null,
                    },
                    alignment: question.id == 360615003
                        ? Alignment.centerLeft
                        : null,
                    decoration: BoxDecoration(
                      color: highlightColor ??
                          (isAnswered ? AppColors.cardBackGColor : Colors.white),
                      borderRadius: isDesktop
                          ? BorderRadius.all(Radius.circular(12.r))
                          : null,
                    ),
                    padding: question.drawBox! ? cardPadding : EdgeInsets.zero,
                    child: child,
                  );
                },
                selector:
                    (BuildContext context, QuestionWrapper questionWrapper) =>
                        questionWrapper.isAnswered,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    /*Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if(question.code != null && question.code!.isNotEmpty)
                            Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: InkWell(
                                    hoverColor: Colors.transparent,
                                    splashColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () {
                                      PopupHandler.showQuestionCodePopup(
                                          context, question.code!);
                                    },
                                    child: StyledText(
                                      text: "(${question.code})",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium!
                                          .copyWith(
                                              color: const Color(0xffFF0000),
                                              fontWeight: FontWeight.bold),
                                      tags: {
                                        'u': StyledTextTag(
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium!
                                                .copyWith(
                                                    decoration: TextDecoration
                                                        .underline,
                                                    color:
                                                        const Color(0xffFF0000),
                                                    fontWeight:
                                                        FontWeight.bold)),
                                      },
                                    )),
                              ),
                        Expanded(
                          child: Row(
                            children: [
                              if (question.title != null &&
                                  question.title!.isNotEmpty)
                                Expanded(
                                  child: Html(
                                    data: question.title,
                                    shrinkWrap: true,
                                    style: FormBuilderTextStyle.htmlTextStyle(
                                        false),
                                  ),
                                ),
                              if (question.flags.isNotEmpty)
                                FlagOverlayWidget(flagList: question.flags)
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (question.description != null &&
                        question.description!.isNotEmpty)
                      Html(
                        data: question.description,
                        style: FormBuilderTextStyle.htmlTextStyle(false),
                      ),*/

                    if (question.id == 10018005 &&
                        questionWrapper.subQuestionWrappers.isNotEmpty)
                      _buildAppetite(title)
                    else ...[
                      title,
                      if (question.id == 701124001)
                        PhysicianDmeDetails(questionWrapper: questionWrapper)
                      else if (isDisciplineInstructions)
                        DisciplineDischargeInstructions(
                          questionWrapper: questionWrapper,
                        )
                      else if (question.id == physicianOrderVerbalQuestionId &&
                          questionWrapper.subQuestionWrappers.isNotEmpty)
                        VerbalOrderSection(questionWrapper: questionWrapper)
                      else if (question.answerType == AnswerType.static)
                        FullyStaticQuestionRepo.getQuestion(
                            questionWrapper, templetName)
                      else
                        ...questionWrapper.subQuestionWrappers.map(
                          (subQuestionWrapper) => StaticQuestionRenderer(
                            subQuestionWrapper: subQuestionWrapper,
                            questionId: question.id,
                            compact: isRnStartOfCareAdvanceDirectives,
                          ),
                        ),
                    ],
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
    return isCompactFlowsheet
        ? Align(alignment: Alignment.centerLeft, child: questionBox)
        : questionBox;
  }

  Widget _buildAppetite(Widget title) {
    final groups = questionWrapper.subQuestionWrappers;
    final radio = StaticQuestionRenderer(
      subQuestionWrapper: groups.first,
      questionId: questionWrapper.question.id,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 450) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, radio],
              );
            }
            return Row(
              children: [
                SizedBox(width: 90, child: title),
                Expanded(child: radio),
              ],
            );
          },
        ),
        for (final group in groups.skip(1))
          StaticQuestionRenderer(
            subQuestionWrapper: group,
            questionId: questionWrapper.question.id,
          ),
      ],
    );
  }
}
