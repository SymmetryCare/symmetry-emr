import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';

class StaticInfoWidget extends StatelessWidget {
  final StaticQuestionModel subQuestion;

  const StaticInfoWidget({super.key, required this.subQuestion});

  @override
  Widget build(BuildContext context) {
    // In a narrow card a title with its item code gets ~70 px beside the
    // value and breaks inside words, so the value goes under it.
    if (subQuestion.code?.isNotEmpty ?? false) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            _build(context, constraints.maxWidth < 330),
      );
    }
    return _build(context, false);
  }

  Widget _build(BuildContext context, bool stacked) {
    return subQuestion.scrollAxisAlignment == OptionsAlignment.horizontal &&
            !stacked
        ? Row(
            children: [
              Expanded(
                child: getTitleWidget(context),
              ),
              if(subQuestion.description.isNotEmpty)
              Expanded(child: getDescriptionWidget)
            ],
          )
        : Column(
            children: [
              getTitleWidget(context),
              getDescriptionWidget,
            ],
          );
  }

  Widget getTitleWidget(BuildContext context) {
    return subQuestion.title.isEmpty?const SizedBox():Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        (subQuestion.code != null && subQuestion.code!.isNotEmpty)
            ? QuestionMarkupCode(code:subQuestion.code!)
            : const SizedBox(
                width: 1,
              ),
        Expanded(
          child: Html(
            data: subQuestion.title,
            style: FormBuilderTextStyle.htmlTextStyle(false),
          ),
        ),
      ],
    );
  }

  get getDescriptionWidget => subQuestion.description.isEmpty?const SizedBox():Html(
        data: subQuestion.description,
        style: FormBuilderTextStyle.htmlTextStyle(false),
      );
}
