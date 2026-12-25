import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/option_grid.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_hover_tooltip.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

class StaticCheckBoxWidget extends StatelessWidget {
  const StaticCheckBoxWidget({
    super.key,
    required this.subQuestionWrapper,
    this.enabled = true,
    this.columnCount,
    this.firstElementWidthMultiplier = 1,
    this.optionPadding,
    this.labelSpacing = 4,
    this.alignDetail = false,
  });

  final SubQuestionWrapper subQuestionWrapper;
  final bool enabled;
  final EdgeInsets? optionPadding;
  final double labelSpacing;
  final bool alignDetail;

  //To Handle the gird
  final int? columnCount;
  final double firstElementWidthMultiplier;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          final subQuestion = subQuestionWrapper.subQuestion;
          // return subQuestion.scrollAxisAlignment == OptionsAlignment.horizontal
          return false
              ? Responsive.isMobile(context)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (subQuestion.title.isNotEmpty)
                          getTitleWidget(context, subQuestion),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (subQuestion.optionsAlignment ==
                                OptionsAlignment.horizontal)
                              getWrappedOptionsWidget(
                                  context, subQuestionWrapper)
                            else
                              ...getWidget(context,
                                  subQuestionWrapper: subQuestionWrapper),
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
                                getWrappedOptionsWidget(
                                    context, subQuestionWrapper)
                              else
                                ...getWidget(context,
                                    subQuestionWrapper: subQuestionWrapper),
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
                      SizedBox(
                          width: MediaQuery.sizeOf(context).width,
                          child: getWrappedOptionsWidget(
                              context, subQuestionWrapper))
                    else
                      ...getWidget(context,
                          subQuestionWrapper: subQuestionWrapper),
                  ],
                );
        },
      ),
    );
  }

  Widget getWrappedOptionsWidget(
    BuildContext context,
    SubQuestionWrapper subQuestionWrapper,
  ) {
    return LayoutBuilder(builder: (context, constraints) {
      final wantedColumns = calculateColumnCount(subQuestionWrapper, context);
      // Fewer columns when a label's words would not fit, all equally wide.
      final fitting = OptionLabelSize.columns(
        context,
        subQuestionWrapper.subQuestion.options.map((o) => o.label),
        // A wider first column leaves less for the others.
        constraints.maxWidth / math.max(1.0, firstElementWidthMultiplier),
        max: wantedColumns,
      );
      if (fitting < wantedColumns) {
        final width = (constraints.maxWidth / fitting).floorToDouble();
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            for (final option in subQuestionWrapper.subQuestion.options)
              SizedBox(
                width: width,
                child: _getCheckbox(subQuestionWrapper, option),
              ),
          ],
        );
      }
      final finalColumnCount = wantedColumns;

      // Regular Item Width
      double baseItemWidth = (constraints.maxWidth / finalColumnCount);
      //If First item is wider then calculate it's width
      double firstItemWidth = baseItemWidth * firstElementWidthMultiplier;
      //Calculate remaining width
      final availableItemWidth = constraints.maxWidth - firstItemWidth;
      //Recalculate width for remaining items
      final otherItemWidth = availableItemWidth / (finalColumnCount - 1);

      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          ...subQuestionWrapper.subQuestion.options.map(
            (option) {
              return SizedBox(
                width:
                    subQuestionWrapper.subQuestion.options.indexOf(option) == 0
                        ? firstItemWidth
                        : otherItemWidth,
                child: _getCheckbox(subQuestionWrapper, option),
              );
            },
          )
        ],
      );
    });
    return Wrap(
      children: [
        ...getWidget(context, subQuestionWrapper: subQuestionWrapper),
      ],
    );
  }

  int calculateColumnCount(
      SubQuestionWrapper subQuestionWrapper, BuildContext context) {
    /// If there is only one option then column count will be 1.
    /// If we have explicitly passed column count from widget then that will be used.
    /// Else based on mobile and desktop; it wil lbe used.
    return subQuestionWrapper.subQuestion.options.length <= 1
        ? 1
        : (columnCount ?? (Responsive.isMobile(context) ? 2 : 4));
  }

  Widget getTitleWidget(BuildContext context, StaticQuestionModel subQuestion) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        (subQuestion.code != null && subQuestion.code!.isNotEmpty)
            ? Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: InkWell(
                    hoverColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () {
                      PopupHandler.showQuestionCodePopup(
                          context, subQuestion.code!);
                    },
                    child: Text(
                      "(${subQuestion.code})",
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: const Color(0xffFF0000),
                          fontWeight: FontWeight.bold),
                    )),
              )
            : const SizedBox(
                width: 0,
              ),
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
      {required SubQuestionWrapper subQuestionWrapper}) {
    return subQuestionWrapper.subQuestion.options
        .map((option) => _getCheckbox(subQuestionWrapper, option))
        .toList();
  }

  DynamicCheckboxElement _getCheckbox(
      SubQuestionWrapper subQuestionWrapper, StaticOptionModel option) {
    return DynamicCheckboxElement(
      label: option.label,
      value: option.value,
      selected: option.selected,
      onTap: (bool value, index) {
        subQuestionWrapper.toggleOption(index);
      },
      index: option.index,
      optionsAlignment: OptionsAlignment.horizontal,
      padding: optionPadding,
      labelSpacing: labelSpacing,
      alignDetail: alignDetail,
      popupCode: option.popupCode,
      questionTitle: subQuestionWrapper.subQuestion.title,
      onPopupValueChange: (popupValue) {
        subQuestionWrapper.addNotesToOption(option.index, popupValue);
      },
      enabled: enabled,
    );
  }
}
