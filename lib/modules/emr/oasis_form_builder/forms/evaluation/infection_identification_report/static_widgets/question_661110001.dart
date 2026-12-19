import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_card_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_info_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question661110001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question661110001({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final isDesktop = Responsive.isDesktop(context);
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    return !isDesktop
        ? Padding(
          padding:  EdgeInsets.symmetric(horizontal: 10.w),
          child: Column(
              spacing: 10.h,
              children: [
                StaticInfoWidget(subQuestion: subQuestionWrappers[0].subQuestion),
                StaticDateFieldWidget(subQuestionWrapper: subQuestionWrappers[1]),
                StaticTextFieldWidget(subQuestionWrapper: subQuestionWrappers[2]),
                StaticTextFieldWidget(subQuestionWrapper: subQuestionWrappers[3]),
                sbh(10)
              ],
            ),
        )
        : Padding(
            padding: const EdgeInsetsDirectional.only(start: 50),
            child: Row(
              spacing: 28,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 565,
                      child: StaticInfoWidget(
                          subQuestion: subQuestionWrappers[0].subQuestion),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: 24,
                    children: [
                      for (final group in subQuestionWrappers.skip(1))
                        AppCardWidget(
                          backgroundColor: Colors.white,
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.fromLTRB(46, 16, 28, 16),
                          children: [
                            ListenableBuilder(
                              listenable: group,
                              builder: (context, _) {
                                final isDate = group == subQuestionWrappers[1];
                                final date = StaticDateFieldWidget(
                                    subQuestionWrapper: group);
                                final text = StaticTextFieldWidget(
                                    subQuestionWrapper: group);
                                return Row(
                                  children: [
                                    SizedBox(
                                      width: 124,
                                      child: isDate
                                          ? date.getTitleWidget(
                                              context, group.subQuestion)
                                          : text.getTitleWidget(
                                              context, group.subQuestion),
                                    ),
                                    Flexible(
                                      child: SizedBox(
                                        width: isDate ? 166 : 432,
                                        child: isDate
                                            ? date.getOptionsWidgets(
                                                context, group, false).single
                                            : text.getOptionsWidgets(
                                                context, group).single,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
  }
}
