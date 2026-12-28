import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/text_popup_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_hover_tooltip.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';

class StaticRadioWidget extends StatelessWidget {
  const StaticRadioWidget({
    super.key,
    required this.subQuestionWrapper,
    this.enabled = true,
    this.compact = false,
    this.alignDetail = false,
  });

  final SubQuestionWrapper subQuestionWrapper;
  final bool enabled;
  final bool compact;
  final bool alignDetail;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final questionId = context.read<QuestionWrapper?>()?.question.id ?? 0;
    if (!isMobile &&
        !compact &&
        const {43, 47, 55}.contains(questionId ~/ 10000000) &&
        subQuestionWrapper.subQuestion.scrollAxisAlignment ==
            OptionsAlignment.horizontal) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            _build(stacked: constraints.maxWidth < 330),
      );
    }
    return _build(stacked: isMobile);
  }

  Widget _build({required bool stacked}) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
          builder: (BuildContext context, subQuestionWrapper, Widget? child) {
            final subQuestion = subQuestionWrapper.subQuestion;
            if (compact &&
                subQuestion.scrollAxisAlignment == OptionsAlignment.horizontal) {
              return Wrap(
                spacing: 26,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (subQuestion.title.isNotEmpty)
                    getTitleWidget(context, subQuestion),
                  Wrap(
                    spacing: 24,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: getWidget(context, subQuestionWrapper),
                  ),
                  if (subQuestion.flags.isNotEmpty)
                    FlagOverlayWidget(flagList: subQuestion.flags),
                ],
              );
            }
            return subQuestion.scrollAxisAlignment ==
                OptionsAlignment.horizontal
                ? stacked
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                getTitleWidget(context, subQuestion),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subQuestion.optionsAlignment ==
                        OptionsAlignment.horizontal)
                      Wrap(
                        spacing: 20,
                        children: [
                          ...getWidget(context, subQuestionWrapper),
                        ],
                      )
                    else
                      ...getWidget(context, subQuestionWrapper),
                  ],
                ),
                if (subQuestion.flags.isNotEmpty)
                  FlagOverlayWidget(flagList: subQuestion.flags)
              ],
            )
                : Row(
              children: [
                if (subQuestion.title.isNotEmpty)
                  Expanded(
                    flex: 4,
                    child: getTitleWidget(context, subQuestion),
                  ),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subQuestion.optionsAlignment ==
                          OptionsAlignment.horizontal)
                        Wrap(
                          spacing: 20,
                          children: [
                            ...getWidget(context, subQuestionWrapper),
                          ],
                        )
                      else
                        ...getWidget(context, subQuestionWrapper),
                    ],
                  ),
                ),
                if (subQuestion.flags.isNotEmpty)
                  FlagOverlayWidget(flagList: subQuestion.flags)
              ],
            )
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (subQuestion.title.isNotEmpty)
                      Expanded(child: getTitleWidget(context, subQuestion)),
                    if (subQuestion.flags.isNotEmpty)
                      FlagOverlayWidget(flagList: subQuestion.flags)
                  ],
                ),
                if (subQuestion.optionsAlignment ==
                    OptionsAlignment.horizontal)
                  Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Wrap(
                      spacing: compact ? 12 : 20,
                      children: [
                        ...getWidget(context, subQuestionWrapper),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: EdgeInsets.only(left: alignDetail ? 5 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...getWidget(context, subQuestionWrapper),
                      ],
                    ),
                  )
              ],
            );
          }),
    );

    // return subQuestion.optionsAlignment == OptionsAlignment.horizontal
    //     ? Wrap(
    //         runSpacing: 14.w,
    //         spacing: 10.h,
    //         children: subQuestion.options
    //             .map(
    //               (e) => getWidget(context, static: e),
    //             )
    //             .toList(),
    //       )
    //     : Column(
    //         children: subQuestion.options
    //             .map(
    //               (e) => getWidget(context, static: e),
    //             )
    //             .toList(),
    //       );
  }

  Widget getTitleWidget(BuildContext context, StaticQuestionModel subQuestion) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (subQuestion.code != null && subQuestion.code!.isNotEmpty)
          QuestionMarkupCode(code: subQuestion.code!),
        Flexible(
          child: Html(
            data: subQuestion.title,
            shrinkWrap: true,
            style: FormBuilderTextStyle.htmlTextStyle(false),
          ),
        ),
      ],
    );
  }

  List<Widget> getWidget(BuildContext context,
      SubQuestionWrapper subQuestionWrapper) {
    return subQuestionWrapper.subQuestion.options
        .map(
          (option) =>
          StaticRadioElement(
            subQueWrapper: subQuestionWrapper,
            optionIndex: option.index,
            enabled: enabled,
            compact: compact,
            alignDetail: alignDetail,
          ),
    )
        .toList();
  }
}

class StaticRadioElement extends StatelessWidget {
  const StaticRadioElement({
    super.key,
    required this.subQueWrapper,
    required this.optionIndex,
    this.enabled = true,
    this.compact = false,
    this.alignDetail = false,
    this.labelBeforeRadio = false,
    this.tightLabel = false,
  });

  final SubQuestionWrapper subQueWrapper;
  final int optionIndex;
  final bool enabled;
  final bool compact;
  final bool alignDetail;
  final bool labelBeforeRadio;
  final bool tightLabel;

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      final option = subQueWrapper.subQuestion.options[optionIndex];
      final labelStyle = FormBuilderTextStyle.enableDisableHtmlStyle(enabled);
      if (tightLabel) labelStyle['body']!.margin = Margins.zero;
      final showDetail = option.selected && (option.popupCode ?? '').isNotEmpty;
      var subQuestion = subQueWrapper.subQuestion;
      var groupValue = subQuestion.options
          .firstWhereOrNull((option) => option.selected)
          ?.value;
      return Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: labelBeforeRadio ? TextDirection.rtl : null,
        children: [
          SizedBox(
            height: compact ? 24 : 15.h,
            // Fixed logical px: ScreenUtil runs on a 360-wide design, so
            // `15.w` was ~60 px on desktop and squeezed the label.
            width: 24,
            child: Radio(
              value: option.value,
              groupValue: groupValue,
              activeColor: enabled
                  ? AppColors.textGreyColor
                  : AppColors.textGreyColor.withAlpha(50),
              fillColor: WidgetStatePropertyAll(enabled
                  ? AppColors.textGreyColor
                  : AppColors.textGreyColor.withAlpha(50)),
              onChanged: (value) {
                if (!enabled) {
                  return;
                }
                if ((option.popupCode ?? '').isNotEmpty) {
                  PopupHandler.showPopup(context, option.popupCode!,
                          (popupValue) {
                        subQueWrapper.addNotesToOption(
                            option.index, popupValue);
                        groupValue = popupValue;
                        subQueWrapper.toggleOption(optionIndex);
                        // for (var i in subQuestion.options) {
                        //   i.selected = (popupValue == i.value);
                        // }
                        // subQueWrapper.forceNotify();
                      }, title: textPopupTitle(subQueWrapper.subQuestion.title, option.label));
                } else {
                  groupValue = value ?? "";
                  subQueWrapper.toggleOption(optionIndex);
                  // for (var i in subQuestion.options) {
                  //   i.selected = (value == i.value);
                  // }
                  // subQueWrapper.forceNotify();
                }
              },
            ),
          ),
          customWidth(4),
          Flexible(
            fit: alignDetail && showDetail ? FlexFit.tight : FlexFit.loose,
            flex: alignDetail && showDetail ? 2 : 1,
            child: Html(
              data: option.label,
              shrinkWrap: true,
              style: labelStyle,
              // style: FormBuilderTextStyle.normal10style,
            ),
          ),
          if (showDetail)
            Flexible(
              fit: alignDetail ? FlexFit.tight : FlexFit.loose,
              flex: alignDetail ? 3 : 1,
              child: Html(
                data: ': <i>${option.value}</i>',
                shrinkWrap: true,
                style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
                // style: FormBuilderTextStyle.normal10style,
              ),
            ),
        ],
      );
    });
  }
}
