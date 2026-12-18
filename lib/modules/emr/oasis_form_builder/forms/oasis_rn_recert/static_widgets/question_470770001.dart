import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_option_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question470770001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question470770001({super.key, required this.questionWrapper});

  bool get _isSkilledNursingVisitNote =>
      questionWrapper.question.id == 360614001;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    if (_isSkilledNursingVisitNote) {
      final rows = questionWrapper.subQuestionWrappers;
      return LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.only(right: constraints.maxWidth >= 720 ? 54 : 0),
          child: Column(
            children: [
              for (var index = 0; index < rows.length; index++) ...[
                _getRow(rows[index], isMobile),
                if (index != 1) const Divider(height: 1, thickness: 1),
                if (index == 0) const SizedBox(height: 20),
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

  Widget _getRow(SubQuestionWrapper subQuestionWrapper, bool isMobile) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder:
            (BuildContext context, SubQuestionWrapper value, Widget? child) {
          final option1 = subQuestionWrapper.subQuestion.options[0];
          final option2 = subQuestionWrapper.subQuestion.options[1];
          final title = TitleDescription(
            title: subQuestionWrapper.subQuestion.title,
          );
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
            borderRadius: _isSkilledNursingVisitNote ? 16 : 12,
            shadow: shadow,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isSkilledNursingVisitNote)
                _buildVisitNoteRow(title, firstButton, secondButton)
              else
                Row(
                  children: [
                    Expanded(
                      flex: 10,
                      child: title,
                    ),
                    isMobile
                        ? const SizedBox(
                            width: 10,
                          )
                        : const Spacer(),
                    Expanded(
                      flex: isMobile ? 4 : 3,
                      child: firstButton,
                    ),
                    SizedBox(
                      width: isMobile ? 10 : 25,
                    ),
                    Expanded(
                      flex: isMobile ? 5 : 3,
                      child: secondButton,
                    ),
                  ],
                ),
              if (option1.popupCode != null && option1.selected)
                Html(
                  data: "<b>Additional Details:</b> <i>${option1.value}</i>",
                  style: FormBuilderTextStyle.htmlTextStyle(false),
                )
            ],
          );
        },
      ),
    );
  }

  Widget _buildVisitNoteRow(Widget title, Widget first, Widget second) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final buttons = SizedBox(
            width: 316,
            child: Row(
              spacing: 12,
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
                Align(alignment: Alignment.centerRight, child: buttons),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 16),
              buttons,
            ],
          );
        },
      ),
    );
  }
}
