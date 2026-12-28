import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_option_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question470770001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question470770001({super.key, required this.questionWrapper});

  bool get _isSkilledNursingVisitNote =>
      questionWrapper.question.id == 360614001;
  bool _usesCompactObjectiveLayout(BuildContext context) {
    final id = questionWrapper.question.id;
    return id == 370624001 ||
        id == 380640001 ||
        FormPatientScope.formIdOf(context) == 38;
  }
  bool get _isSpeechTherapyVisitNote => questionWrapper.question.id == 390650001;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final compact = _usesCompactObjectiveLayout(context);
    final usesTherapyLayout = compact || _isSpeechTherapyVisitNote;
    if (_isSkilledNursingVisitNote || usesTherapyLayout) {
      final rows = questionWrapper.subQuestionWrappers;
      return LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: compact
              ? const EdgeInsets.fromLTRB(18, 0, 18, 8)
              : _isSpeechTherapyVisitNote
              ? const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
              : EdgeInsets.only(right: constraints.maxWidth >= 720 ? 54 : 0),
          child: Column(
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                _getRow(
                  rows[index],
                  isMobile,
                  compact: compact,
                  minHeight: usesTherapyLayout && constraints.maxWidth >= 720
                      ? switch (index) {
                          0 when compact => 68.0,
                          3 => 90.0,
                          4 => 84.0,
                          _ => 75.0,
                        }
                      : 0,
                ),
                if (index != 1) const Divider(height: 1, thickness: 1),
                if (index == 0)
                  SizedBox(
                    height: usesTherapyLayout && constraints.maxWidth >= 720
                        ? 96
                        : 20,
                  ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        _getRow(questionWrapper.subQuestionWrappers[0], isMobile),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[1], isMobile),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[2], isMobile),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[3], isMobile),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[4], isMobile),
      ],
    );
  }

  Widget _getDivider() {
    return const Divider();
  }

  Widget _getRow(
    SubQuestionWrapper subQuestionWrapper,
    bool isMobile, {
    bool compact = false,
    double minHeight = 0,
  }) {
    final usesTherapyLayout = compact || _isSpeechTherapyVisitNote;
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder:
            (BuildContext context, SubQuestionWrapper value, Widget? child) {
          final option1 = subQuestionWrapper.subQuestion.options[0];
          final option2 = subQuestionWrapper.subQuestion.options[1];
          final titleText = subQuestionWrapper.subQuestion.title;
          final titleStyle = FormBuilderTextStyle.htmlTextStyle(false);
          titleStyle['body']!.margin = Margins.zero;
          final title = usesTherapyLayout
              ? Html(data: titleText, shrinkWrap: true, style: titleStyle)
              : TitleDescription(title: titleText);
          final buttonContentPadding = compact
              ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
              : const EdgeInsets.all(4);
          final shadow = _isSkilledNursingVisitNote
              ? BoxShadow(
                  color: Colors.black.withAlpha(55),
                  offset: const Offset(0, 3),
                  blurRadius: 4,
                )
              : null;
          final firstButton = DynamicOptionElement(
            disableValueShow: true,
            isTitleCenter: true,
            label: option1.label,
            value: option1.value,
            selected: option1.selected,
            onTap: (_, __) {
              if (option1.popupCode != null && !option1.selected) {
                PopupHandler.showPopup(context, option1.popupCode!, (newValue) {
                  subQuestionWrapper.addNotesToOption(option1.index, newValue);
                  subQuestionWrapper.toggleOption(option1.index);
                });
              } else {
                subQuestionWrapper.toggleOption(option1.index);
              }
            },
            index: option1.index,
            optionsAlignment: OptionsAlignment.vertical,
            contentPadding: buttonContentPadding,
            borderRadius: _isSkilledNursingVisitNote ? 16 : 12,
            shadow: shadow,
          );
          final secondButton = DynamicOptionElement(
            isTitleCenter: true,
            label: option2.label,
            value: option2.value,
            selected: option2.selected,
            onTap: (_, __) {
              subQuestionWrapper.toggleOption(option2.index);
            },
            index: option2.index,
            optionsAlignment: OptionsAlignment.vertical,
            contentPadding: buttonContentPadding,
            borderRadius: _isSkilledNursingVisitNote ? 16 : 12,
            shadow: shadow,
          );
          final standardRow = Row(
            children: [
              Expanded(flex: 10, child: title),
              if (isMobile) const SizedBox(width: 10) else const Spacer(),
              Expanded(flex: isMobile ? 4 : 3, child: firstButton),
              SizedBox(width: isMobile ? 10 : 25),
              Expanded(flex: isMobile ? 5 : 3, child: secondButton),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isSkilledNursingVisitNote || usesTherapyLayout)
                _buildVisitNoteRow(
                  title,
                  firstButton,
                  secondButton,
                  minHeight: minHeight,
                  compact: compact,
                )
              else if (const {430705001, 470770001}
                  .contains(questionWrapper.question.id))
                LayoutBuilder(builder: (context, constraints) {
                  if (constraints.maxWidth >= 450) return standardRow;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      title,
                      Row(
                        spacing: 10,
                        children: [
                          Expanded(child: firstButton),
                          Expanded(child: secondButton),
                        ],
                      ),
                    ],
                  );
                })
              else
                standardRow,
              if (option1.popupCode != null && option1.selected)
                Padding(
                  padding: usesTherapyLayout
                      ? const EdgeInsets.symmetric(vertical: 8)
                      : EdgeInsets.zero,
                  child: Html(
                    data: "<b>Additional Details:</b> <i>${option1.value}</i>",
                    style: usesTherapyLayout
                        ? titleStyle
                        : FormBuilderTextStyle.htmlTextStyle(false),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVisitNoteRow(
    Widget title,
    Widget first,
    Widget second, {
    required double minHeight,
    required bool compact,
  }) {
    final usesTherapyLayout = compact || _isSpeechTherapyVisitNote;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final buttons = usesTherapyLayout && constraints.maxWidth < 240
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [first, second],
                )
              : SizedBox(
                  width: usesTherapyLayout ? 259 : 316,
                  child: Row(
                    spacing: usesTherapyLayout ? 7 : 12,
                    children: [
                      Expanded(child: first),
                      Expanded(child: second),
                    ],
                  ),
                );
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                if (usesTherapyLayout) const SizedBox(height: 4),
                Align(alignment: Alignment.centerRight, child: buttons),
              ],
            );
          }
          return ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: minHeight == 0 ? 0 : minHeight - 16,
            ),
            child: Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 16),
                buttons,
                if (compact && constraints.maxWidth >= 720)
                  const SizedBox(width: 48),
              ],
            ),
          );
        },
      ),
    );
  }
}
