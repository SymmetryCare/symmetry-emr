import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/option_grid.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/text_popup_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/option_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:provider/provider.dart';

class DynamicRadioSection extends StatelessWidget {
  const DynamicRadioSection({
    super.key,
    required this.questionWrapper,
  });

  final QuestionWrapper questionWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, subQuestionWrapper, Widget? child) {
        final question = questionWrapper.question;
        return question.optionsAlignment == OptionsAlignment.horizontal
            ? getWrappedOptionsWidget(context, questionWrapper)
            : Padding(
                padding: question.id == 50141005
                    ? EdgeInsets.zero
                    : const EdgeInsets.only(left: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: question.id == 50141005 ? 4 : 0,
                  children: getWidget(context, questionWrapper),
                ),
              );
      }),
    );
  }

  Widget getWrappedOptionsWidget(
      BuildContext context, QuestionWrapper questionWrapper) {
    final subQuestion = questionWrapper.question;
    var groupValue = subQuestion.options
        ?.firstWhereOrNull((option) => option.selected)
        ?.value;
    if (subQuestion.id == 50141003) {
      return Wrap(
        spacing: 12,
        children: [
          for (final option in subQuestion.options!)
            SizedBox(
              width: 112,
              child: _getRadio(
                  option, groupValue, context, questionWrapper, subQuestion),
            ),
        ],
      );
    }
    return LayoutBuilder(builder: (context, constraints) {
      final columnCount = subQuestion.id == 10005001
          ? (constraints.maxWidth / 100).floor().clamp(1, 3)
          : OptionLabelSize.columns(
              context,
              subQuestion.options!.map((o) => o.label),
              constraints.maxWidth,
            );
      final itemWidth = (constraints.maxWidth / columnCount).floorToDouble();
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          ...questionWrapper.question.options!.map(
            (option) => SizedBox(
              width: itemWidth,
              child: _getRadio(
                  option, groupValue, context, questionWrapper, subQuestion),
            ),
          )
        ],
      );
    });
  }

  List<Widget> getWidget(
      BuildContext context, QuestionWrapper questionWrapper) {
    final subQuestion = questionWrapper.question;
    var groupValue = subQuestion.options
        ?.firstWhereOrNull((option) => option.selected)
        ?.value;
    return subQuestion.options
            ?.map((option) => _getRadio(
                option, groupValue, context, questionWrapper, subQuestion))
            .toList() ??
        [];
  }

  Row _getRadio(
      OptionDataModel option,
      String? groupValue,
      BuildContext context,
      QuestionWrapper questionWrapper,
      QuestionDataModel subQuestion) {
    final compact = subQuestion.id == 10005001 ||
        subQuestion.id == 50141003 ||
        subQuestion.id == 50141005;
    final labelStyle = FormBuilderTextStyle.htmlTextStyle(false);
    if (compact) labelStyle['body']!.margin = Margins.zero;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: compact ? 0 : 8),
          child: SizedBox(
            height: compact ? 32 : 15.h,
            // Not `15.w`: ~60 px on desktop, which squeezed the label.
            width: 24,
            child: Radio(
              value: option.value,
              groupValue: groupValue,
              activeColor: AppColors.textGreyColor,
              fillColor: const WidgetStatePropertyAll(AppColors.textGreyColor),
              onChanged: (value) {
                if ((option.popupCode ?? '').isNotEmpty) {
                  PopupHandler.showPopup(context, option.popupCode!,
                      (popupValue) {
                    questionWrapper.addNotesToOption(option.index, popupValue);
                    groupValue = popupValue;
                    for (OptionDataModel i in subQuestion.options ?? []) {
                      i.selected = (popupValue == i.value);
                    }
                    questionWrapper.forceNotify();
                  }, title: textPopupTitle(subQuestion.title, option.label));
                } else {
                  groupValue = value ?? "";
                  for (OptionDataModel i in subQuestion.options ?? []) {
                    i.selected = (value == i.value);
                  }
                  questionWrapper.forceNotify();
                }
              },
            ),
          ),
        ),
        customWidth(subQuestion.id == 50141005 ? 16 : (compact ? 6 : 4)),
        Flexible(
          child: Html(
            data: option.label,
            shrinkWrap: true,
            style: labelStyle,
            // style: AppTextStyle.normal10style,
          ),
        ),
        if (option.selected && (option.popupCode ?? '').isNotEmpty)
          Flexible(
            child: Html(
              data: ': <i>${option.value}</i>',
              shrinkWrap: true,
              style: FormBuilderTextStyle.htmlTextStyle(false),
              // style: AppTextStyle.normal10style,
            ),
          ),
      ],
    );
  }
}
