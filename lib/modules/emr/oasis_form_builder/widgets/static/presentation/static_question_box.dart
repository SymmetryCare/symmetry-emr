import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/full_static_question_repo.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_renderer.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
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
    final question = questionWrapper.question;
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
      360618002 => EdgeInsets.fromLTRB(18, 16, 28, isDesktop ? 140 : 36),
      10019002 || 10019003 || 10019005 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      10024002 || 10024003 =>
        const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      _ => EdgeInsets.symmetric(
          horizontal: 10.w, vertical: isDesktop ? 10.h : 20.h),
    };
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: 10.w, vertical: isDesktop ? 10.h : 0),
      child: Column(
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
                    constraints: question.id == 360615003
                        ? const BoxConstraints(minHeight: 64)
                        : null,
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
                      if (question.answerType == AnswerType.static)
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
