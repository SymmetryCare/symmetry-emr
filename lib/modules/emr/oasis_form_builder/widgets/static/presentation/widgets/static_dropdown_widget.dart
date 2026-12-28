import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_hover_tooltip.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/overlays/anchored_form_dropdown.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';

class StaticDropdownWidget extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final bool forceScrollAxis;

  /// In the horizontal layout an empty title still reserves 4/9 of the width.
  /// Set this when the caller draws its own label beside the dropdown.
  final bool hideEmptyTitle;
  final bool openBelowField;
  final double? minInlineWidth;

  const StaticDropdownWidget({
    super.key,
    required this.subQuestionWrapper,
    this.forceScrollAxis = false,
    this.hideEmptyTitle = false,
    this.openBelowField = false,
    this.minInlineWidth,
  });

  @override
  Widget build(BuildContext context) {
    final inline = !Responsive.isMobile(context) || forceScrollAxis;
    final questionId = context.read<QuestionWrapper?>()?.question.id ?? 0;
    if (inline &&
        !forceScrollAxis &&
        (minInlineWidth != null ||
            const {43, 47, 55}.contains(questionId ~/ 10000000)) &&
        subQuestionWrapper.subQuestion.scrollAxisAlignment ==
            OptionsAlignment.horizontal) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            _build(inline: constraints.maxWidth >= (minInlineWidth ?? 330)),
      );
    }
    return _build(inline: inline);
  }

  Widget _build({required bool inline}) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          final subQuestion = subQuestionWrapper.subQuestion;
          return subQuestion.scrollAxisAlignment == OptionsAlignment.horizontal &&
                  inline
              ? Row(
                  children: [
                    if (!(hideEmptyTitle && subQuestion.title.isEmpty))
                      Expanded(
                        flex: 4,
                        child: getTitleWidget(context, subQuestion),
                      ),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          ...getOptionsWidgets(context, subQuestionWrapper),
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
                        if(subQuestion.title.isNotEmpty)
                        Expanded(child: getTitleWidget(context, subQuestion)),
                        if (subQuestion.flags.isNotEmpty)
                          FlagOverlayWidget(flagList: subQuestion.flags)
                      ],
                    ),
                    if (subQuestion.optionsAlignment ==
                        OptionsAlignment.horizontal)
                      Wrap(
                        spacing: 20,
                        children: [
                          ...getOptionsWidgets(context, subQuestionWrapper),
                        ],
                      )
                    else
                      ...getOptionsWidgets(context, subQuestionWrapper),
                  ],
                );
        },
      ),
    );
  }

  Widget getTitleWidget(BuildContext context, StaticQuestionModel subQuestion) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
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

  List<Widget> getOptionsWidgets(
      BuildContext context, SubQuestionWrapper subQuestionWrapper) {
    return [
      SizedBox(
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: StaticDropdownElement(
                subQuestionWrapper: subQuestionWrapper,
                openBelowField: openBelowField,
                onChanged: (newOption) {
                  subQuestionWrapper.setOption(newOption!.index);
                },
              ),
            ),
          ],
        ),
      )
    ];
  }
}

class StaticDropdownElement extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final Function(StaticOptionModel? option) onChanged;
  final bool compact;
  final bool openBelowField;

  const StaticDropdownElement({
    super.key,
    required this.subQuestionWrapper,
    required this.onChanged,
    this.compact = false,
    this.openBelowField = false,
  });

  @override
  Widget build(BuildContext context) {
    final subQuestion = subQuestionWrapper.subQuestion;
    if (FormPatientScope.usesAnchoredMenus(context)) {
      final options = subQuestion.options;
      final style = FormBuilderTextStyle.normal10style;
      return AnchoredFormDropdown<StaticOptionModel>(
        items: options,
        selected: options.firstWhereOrNull((option) => option.selected),
        labelFor: (option) => option.label,
        onChanged: onChanged,
        hint: '(Select)',
        fieldPadding: compact
            ? const EdgeInsets.fromLTRB(12, 11, 10, 11)
            : EdgeInsets.symmetric(
                horizontal: 10,
                vertical: Responsive.isDesktop(context) ? 5 : 10,
              ),
        fieldRadius: compact ? 6 : 5.r,
        headerStyle: compact ? style.copyWith(fontSize: 15) : style,
        hintStyle: compact
            ? style.copyWith(fontSize: 15, color: AppColors.hintGreyColor)
            : style,
        downIcon: compact
            ? const Icon(Icons.arrow_drop_down, size: 20, color: AppColors.textGreyColor)
            : const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
        maxMenuHeight: openBelowField ? 173 : (options.length > 4 ? 225 : double.infinity),
      );
    }
    if (openBelowField) {
      return _buildBelowFieldDropdown(context, subQuestion.options);
    }
    return CustomDropdown<StaticOptionModel>(
      items: subQuestionWrapper.subQuestion.options,
      onChanged: (newItem) {
        if (newItem != null &&
            newItem !=
                subQuestion.options
                    .firstWhereOrNull((option) => option.selected)) {
          onChanged(newItem);
        }
      },
      initialItem:
          subQuestion.options.firstWhereOrNull((option) => option.selected),
      hintText: '(Select)',
      listItemBuilder: (context, option, _, __) {
        return Text(
          option.label,
          style: FormBuilderTextStyle.normal10style,
        );
      },
      headerBuilder: (context, option, ___) {
        return Text(
          option.label,
          style: compact
              ? FormBuilderTextStyle.normal10style.copyWith(fontSize: 15)
              : FormBuilderTextStyle.normal10style,
        );
      },
      decoration: CustomDropdownDecoration(
          closedBorder: Border.all(color: AppColors.textFieldBorderColor),
          closedBorderRadius: BorderRadius.circular(compact ? 6 : 5.r),
          closedSuffixIcon: compact
              ? const Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: AppColors.textGreyColor,
                )
              : null,
          hintStyle: compact
              ? FormBuilderTextStyle.normal10style.copyWith(
                  fontSize: 15, color: AppColors.hintGreyColor)
              : FormBuilderTextStyle.normal10style),
      closedHeaderPadding: compact
          ? const EdgeInsets.fromLTRB(12, 11, 10, 11)
          : EdgeInsets.symmetric(
              horizontal: 10,
              vertical: Responsive.isDesktop(context) ? 5 : 10,
            ),
    );
  }

  Widget _buildBelowFieldDropdown(
    BuildContext context,
    List<StaticOptionModel> options,
  ) {
    final selected = options.firstWhereOrNull((option) => option.selected);
    final style = FormBuilderTextStyle.normal10style;
    return DropdownButtonHideUnderline(
      child: DropdownButton2<StaticOptionModel>(
        isExpanded: true,
        customButton: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: Responsive.isDesktop(context) ? 5 : 10,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.textFieldBorderColor),
            borderRadius: BorderRadius.circular(5.r),
          ),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(selected?.label ?? '(Select)', style: style),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
            ],
          ),
        ),
        dropdownStyleData: DropdownStyleData(
          maxHeight: 173,
          padding: EdgeInsets.zero,
          elevation: 0,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          scrollbarTheme: ScrollbarThemeData(
            thumbVisibility: const WidgetStatePropertyAll(true),
            thickness: const WidgetStatePropertyAll(5),
            radius: const Radius.circular(4),
            thumbColor: WidgetStatePropertyAll(Colors.grey[300]),
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 41,
          padding: EdgeInsets.symmetric(horizontal: 16),
        ),
        items: [
          for (final option in options)
            if (option != selected || options.length == 1)
              DropdownMenuItem(
                value: option,
                child: Text(option.label, style: style),
              ),
        ],
        onChanged: (option) {
          if (option != null && option != selected) onChanged(option);
        },
      ),
    );
  }
}
