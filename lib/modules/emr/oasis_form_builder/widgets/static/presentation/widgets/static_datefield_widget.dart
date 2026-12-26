import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/picker_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/date_formatter.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_hover_tooltip.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

class StaticDateFieldWidget extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final bool enabled;
  final bool inlineHint;

  const StaticDateFieldWidget({
    super.key,
    required this.subQuestionWrapper,
    this.enabled = true,
    this.inlineHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final questionId = context.read<QuestionWrapper?>()?.question.id ?? 0;
    if (!isMobile && const {30, 43, 47, 55}.contains(questionId ~/ 10000000)) {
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
        builder: (BuildContext context, value, Widget? child) {
          final subQuestion = subQuestionWrapper.subQuestion;
          return subQuestion.scrollAxisAlignment ==
                      OptionsAlignment.horizontal &&
                  !stacked
              ? Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: getTitleWidget(context, subQuestion),
                    ),
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                ...getOptionsWidgets(
                                  context,
                                  subQuestionWrapper,
                                  stacked,
                                ),
                              ],
                            ),
                          ),
                          if (subQuestion.flags.isNotEmpty)
                            FlagOverlayWidget(flagList: subQuestion.flags)
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Responsive.isMobile(context)
                        ? Column(
                            children: [
                              getTitleWidget(context, subQuestion),
                              if (subQuestion.flags.isNotEmpty)
                                FlagOverlayWidget(flagList: subQuestion.flags)
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: getTitleWidget(context, subQuestion),
                              ),
                              if (subQuestion.flags.isNotEmpty)
                                FlagOverlayWidget(flagList: subQuestion.flags)
                            ],
                          ),
                    if (subQuestion.optionsAlignment ==
                        OptionsAlignment.horizontal)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.start,
                        spacing: 20,
                        children: [
                          ...getOptionsWidgets(
                            context,
                            subQuestionWrapper,
                            stacked,
                          ),
                        ],
                      )
                    else
                      ...getOptionsWidgets(
                        context,
                        subQuestionWrapper,
                        stacked,
                      ),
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
        if (subQuestion.code != null && subQuestion.code!.isNotEmpty)
          QuestionMarkupCode(code:subQuestion.code!),
        Expanded(
          child: Html(
            data: subQuestion.title,
            shrinkWrap: true,
            style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
          ),
        ),
      ],
    );
  }

  List<Widget> getOptionsWidgets(
    BuildContext context,
    SubQuestionWrapper subQuestionWrapper,
    bool isMobile, {
    List<double>? optionLabelWidths,
  }) {
    final subQuestion = subQuestionWrapper.subQuestion;
    return [
      for (final (position, option) in subQuestion.options.indexed)
        isMobile
            ? _getMobileView(option, subQuestionWrapper)
            : _getDesktopView(
                option, subQuestionWrapper, optionLabelWidths?[position]),
    ];
  }

  Widget _getDesktopView(StaticOptionModel option,
      SubQuestionWrapper subQuestionWrapper, double? labelWidth) {
    final label = Html(
      data: option.label,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
    return Row(
      children: [
        if (option.label.isNotEmpty)
          if (labelWidth == null)
            Expanded(flex: 4, child: label)
          else
            SizedBox(width: labelWidth, child: label),
        Expanded(
          flex: 5,
          child: FieldWithHint(
            hintText: option.hint,
            inlineHint: inlineHint,
            field: StaticDateFieldElement(
              onDateChange: (DateTime newDateTime) {
                subQuestionWrapper.updateTextFieldValue(
                    option.index, newDateTime.toIso8601String());
              },
              initialDate: DateTime.tryParse(option.value),
              enabled: enabled,
            ),
            hint: Html(
              data: option.hint,
              shrinkWrap: inlineHint,
              style: FormBuilderTextStyle.htmlTextStyle(false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _getMobileView(StaticOptionModel option, SubQuestionWrapper subQuestionWrapper) {
    return Column(
      children: [
        if (option.label.isNotEmpty)
          Html(
            data: option.label,
            style: FormBuilderTextStyle.htmlTextStyle(false),
          ),
        StaticDateFieldElement(
          onDateChange: (DateTime newDateTime) {
            subQuestionWrapper.updateTextFieldValue(
                option.index, newDateTime.toIso8601String());
          },
          initialDate: DateTime.tryParse(option.value),
          enabled: enabled,
        ),
        if (option.hint != null && option.hint!.trim().isNotEmpty)
          Html(
            data: option.hint,
            style: FormBuilderTextStyle.htmlTextStyle(false),
          )
      ],
    );
  }
}

class StaticDateFieldElement extends StatelessWidget {
  final Function(DateTime newDateTime) onDateChange;
  final DateTime? initialDate;
  final bool enabled;

  const StaticDateFieldElement({
    super.key,
    required this.onDateChange,
    this.initialDate,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final field = PickerField(
      value: initialDate == null ? null : formatDate(initialDate!),
      enabled: enabled,
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime(1000),
          lastDate: DateTime(5000),
        );
        if (date != null) {
          onDateChange(date);
        }
      },
    );
    final questionId = context.read<QuestionWrapper?>()?.question.id;
    if (questionId == 661110001 ||
        questionId == 661110002 ||
        questionId == 230513001) {
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: PickerField.dateWidth, child: field),
      );
    }
    return field;
  }
}
