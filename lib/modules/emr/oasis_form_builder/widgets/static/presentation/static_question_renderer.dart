import 'package:flutter/cupertino.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/full_static_sub_question_repo.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_action_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_button_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_info_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_option_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_time_picker_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_upload_widget.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';

class StaticQuestionRenderer extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final int questionId;
  final bool compact;

  const StaticQuestionRenderer({
    super.key,
    required this.subQuestionWrapper,
    required this.questionId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final subQuestion = subQuestionWrapper.subQuestion;
    if (questionId == 360617002 && subQuestion.type == AnswerType.checkbox) {
      return ChangeNotifierProvider.value(
        value: subQuestionWrapper,
        child: Consumer<SubQuestionWrapper>(
          builder: (context, wrapper, _) =>
              _buildCareCoordinationGroup(context, wrapper),
        ),
      );
    }
    if (questionId == 360610004) {
      return ChangeNotifierProvider.value(
        value: subQuestionWrapper,
        child: Consumer<SubQuestionWrapper>(
          builder: (context, wrapper, _) =>
              _buildEndocrineRow(context, wrapper),
        ),
      );
    }
    if (questionId >= 360613002 &&
        questionId <= 360613004 &&
        subQuestion.type != AnswerType.static) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: questionId == 360613004 && subQuestion.id == 2 ? 18 : 10,
        ),
        child: ChangeNotifierProvider.value(
          value: subQuestionWrapper,
          child: Consumer<SubQuestionWrapper>(
            builder: (context, wrapper, _) =>
                _buildInfusionRow(context, wrapper),
          ),
        ),
      );
    }
    if (_usesCompactIntegumentaryStatus ||
        _usesVisitNoteWoundLayout ||
        questionId == 10019003 ||
        questionId == 10019005) {
      return Padding(
        padding:
            EdgeInsets.only(bottom: _isSkilledNursingIntegumentary ? 5 : 8),
        child: ChangeNotifierProvider.value(
          value: subQuestionWrapper,
          child: Consumer<SubQuestionWrapper>(
            builder: (context, wrapper, _) =>
                _buildRnWoundRow(context, wrapper),
          ),
        ),
      );
    }
    final alignLivingArrangementDetails = questionId == 10005003;
    Widget content;
    switch (subQuestion.type) {
      case AnswerType.info:
        content = StaticInfoWidget(subQuestion: subQuestion);
        break;
      case AnswerType.textBox:
        content = StaticTextFieldWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.checkbox:
        content = StaticCheckBoxWidget(
          subQuestionWrapper: subQuestionWrapper,
          optionPadding: compact || alignLivingArrangementDetails
              ? const EdgeInsets.only(left: 5)
              : null,
          labelSpacing: compact && subQuestion.id == 1 ? 14 : 4,
          alignDetail: alignLivingArrangementDetails,
        );
        break;
      case AnswerType.option:
        content = StaticOptionWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.textArea:
        content = StaticTextFieldWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.date:
        content = StaticDateFieldWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.time:
        content = StaticTimePickerWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.dropdown:
        content = StaticDropdownWidget(
          subQuestionWrapper: subQuestionWrapper,
        );
        break;
      case AnswerType.radio:
        content = StaticRadioWidget(
          subQuestionWrapper: subQuestionWrapper,
          compact: compact ||
              questionId == 10003005 ||
              questionId == 10018005 ||
              questionId == 360610002 ||
              questionId == 10024002 ||
              alignLivingArrangementDetails,
          alignDetail: alignLivingArrangementDetails,
        );
        break;
      case AnswerType.upload:
        content = StaticUploadWidget(subQuestionWrapper: subQuestionWrapper);
        break;
      case AnswerType.button:
        content = StaticButtonWidget(subQuestionWrapper: subQuestionWrapper);
        break;
      case AnswerType.static:
        content = FullyStaticSubQuestionRepo.getQuestion(
            subQuestionWrapper, questionId);
        if (questionId == 360613003 && subQuestion.id == 3) {
          content = Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 30),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: content,
              ),
            ),
          );
        }
        break;
      case AnswerType.actionButton:
        content = Align(
            alignment: Alignment.centerLeft,
            child: StaticActionButton(subQuestionWrapper: subQuestionWrapper));
        break;
      default:
        content = const Text('Unknown question type');
    }
    return Container(
      padding: EdgeInsets.only(
        bottom: questionId == 10024002
            ? (subQuestion.id == 1 ? 18 : 4)
            : compact || questionId == 10018005 || questionId == 360610002
                ? 4
                : (alignLivingArrangementDetails ? 8 : 10.h),
      ),
      child: content,
    );
  }

  Widget _buildCareCoordinationGroup(
      BuildContext context, SubQuestionWrapper wrapper) {
    final question = wrapper.subQuestion;
    final isDetails = question.id == 2;
    final checkbox = StaticCheckBoxWidget(
      subQuestionWrapper: wrapper,
      labelSpacing: 8,
    );
    final options = checkbox.getWidget(context, subQuestionWrapper: wrapper);
    const columnGap = 12.0;

    return Padding(
      padding: EdgeInsets.only(top: isDetails ? 8 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          checkbox.getTitleWidget(context, question),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = isDetails
                  ? (width >= 480 ? 2 : 1)
                  : (width >= 480 ? 3 : (width >= 320 ? 2 : 1));
              final cellWidth =
                  ((width - columnGap * (columns - 1)) / columns)
                      .floorToDouble();
              return Wrap(
                spacing: columnGap,
                runSpacing: 4,
                children: [
                  for (final option in options)
                    SizedBox(width: cellWidth, child: option),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEndocrineRow(BuildContext context, SubQuestionWrapper wrapper) {
    final question = wrapper.subQuestion;
    if (question.type == AnswerType.checkbox) {
      final checkbox = StaticCheckBoxWidget(subQuestionWrapper: wrapper);
      return Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          checkbox.getTitleWidget(context, question),
          ...checkbox.getWidget(context, subQuestionWrapper: wrapper),
        ],
      );
    }

    final radio = StaticRadioWidget(subQuestionWrapper: wrapper, compact: true);
    final label = radio.getTitleWidget(context, question);
    final options = Row(
      children: [
        for (final option in radio.getWidget(context, wrapper))
          Expanded(child: option),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, options],
          );
        }
        return Row(
          children: [
            Expanded(flex: 2, child: label),
            Expanded(child: options),
          ],
        );
      },
    );
  }

  Widget _buildInfusionRow(BuildContext context, SubQuestionWrapper wrapper) {
    final question = wrapper.subQuestion;
    if (question.type == AnswerType.checkbox) {
      final checkbox = StaticCheckBoxWidget(subQuestionWrapper: wrapper);
      final label = checkbox.getTitleWidget(context, question);
      final options = checkbox.getWidget(context, subQuestionWrapper: wrapper);
      return Wrap(
        spacing: question.id == 1 ? 14 : 20,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (question.id == 1)
            label
          else
            SizedBox(width: double.infinity, child: label),
          for (final option in options)
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: question.id == 1
                    ? 0
                    : questionId == 360613002
                        ? 116
                        : 125,
              ),
              child: option,
            ),
        ],
      );
    }

    if (question.type == AnswerType.radio) {
      final radio =
          StaticRadioWidget(subQuestionWrapper: wrapper, compact: true);
      return Wrap(
        spacing: 38,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: radio.getWidget(context, wrapper),
      );
    }

    final Widget label;
    final List<Widget> fields;
    if (question.type == AnswerType.date) {
      final date =
          StaticDateFieldWidget(subQuestionWrapper: wrapper, inlineHint: true);
      label = date.getTitleWidget(context, question);
      fields = date.getOptionsWidgets(context, wrapper, false);
    } else {
      final text =
          StaticTextFieldWidget(subQuestionWrapper: wrapper, inlineHint: true);
      label = text.getTitleWidget(context, question);
      fields = text.getOptionsWidgets(context, wrapper);
    }
    final hasUnit = question.options
        .any((option) => option.hint?.trim().isNotEmpty ?? false);
    final isInsertionDate = questionId == 360613003 && question.id == 2;
    final labelWidth = switch (questionId) {
      360613002 => 136.0,
      360613003 => isInsertionDate ? 120.0 : 160.0,
      _ => 200.0,
    };
    final fieldWidth = switch (questionId) {
      360613003 => isInsertionDate ? 172.0 : 334.0,
      _ => 320.0,
    };
    return _labelledWoundRow(
      label: label,
      labelWidth: labelWidth,
      minInlineWidth: labelWidth + 172,
      alignment: CrossAxisAlignment.center,
      control: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: fieldWidth + (hasUnit ? 34 : 0)),
          child: Column(children: fields),
        ),
      ),
    );
  }

  bool get _usesCompactIntegumentaryStatus =>
      questionId == 10019002 || _isSkilledNursingIntegumentary;

  bool get _isSkilledNursingIntegumentary => questionId == 360611001;

  bool get _usesVisitNoteWoundLayout =>
      questionId == 360611002 || questionId == 360611004;

  Widget _buildRnWoundRow(BuildContext context, SubQuestionWrapper wrapper) {
    final question = wrapper.subQuestion;
    if (_usesCompactIntegumentaryStatus && question.type == AnswerType.radio) {
      final radio =
          StaticRadioWidget(subQuestionWrapper: wrapper, compact: true);
      final options = radio.getWidget(context, wrapper);
      return _labelledWoundRow(
        label: radio.getTitleWidget(context, question),
        labelWidth: _isSkilledNursingIntegumentary ? 88 : 130,
        minInlineWidth: _isSkilledNursingIntegumentary
            ? 440
            : (question.id == 4 ? 485 : 440),
        alignment: _isSkilledNursingIntegumentary && question.id != 1
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        control: question.id == 1
            ? LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                      (constraints.maxWidth / 100).floor().clamp(1, 3);
                  final rows = (options.length + columns - 1) ~/ columns;
                  return Table(
                    columnWidths: {
                      0: FlexColumnWidth(
                          _isSkilledNursingIntegumentary ? 1.65 : 1.4),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      for (var row = 0; row < rows; row++)
                        TableRow(children: [
                          for (var col = 0; col < columns; col++)
                            if (col * rows + row < options.length)
                              options[col * rows + row]
                            else
                              const SizedBox.shrink(),
                        ]),
                    ],
                  );
                },
              )
            : Wrap(
                spacing: _isSkilledNursingIntegumentary ? 12 : 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: options,
              ),
      );
    }

    if (question.type == AnswerType.textBox) {
      final textField = StaticTextFieldWidget(subQuestionWrapper: wrapper);
      return _labelledWoundRow(
        label: textField.getTitleWidget(context, question),
        labelWidth: 174,
        alignment: _usesVisitNoteWoundLayout
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        control: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Column(
              children: textField.getOptionsWidgets(context, wrapper),
            ),
          ),
        ),
      );
    }

    final checkbox = StaticCheckBoxWidget(
      subQuestionWrapper: wrapper,
      labelSpacing: _usesCompactIntegumentaryStatus ? 2 : 4,
    );
    final options = checkbox.getWidget(context, subQuestionWrapper: wrapper);
    if (_usesVisitNoteWoundLayout && question.id == 1) {
      return Wrap(
        spacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [checkbox.getTitleWidget(context, question), ...options],
      );
    }

    if (questionId == 360611004) {
      return Wrap(
        spacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: options,
      );
    }

    if (questionId == 360611002 && question.id == 3) {
      return _labelledWoundRow(
        label: checkbox.getTitleWidget(context, question),
        labelWidth: 174,
        control: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 290 || options.length != 5) {
              return Wrap(spacing: 8, children: options);
            }
            return Column(
              spacing: 3,
              children: [
                Row(
                  children: [
                    for (final option in options.take(3))
                      Expanded(child: option),
                  ],
                ),
                Row(
                  children: [
                    Expanded(flex: 2, child: options[3]),
                    Expanded(child: options[4]),
                  ],
                ),
              ],
            );
          },
        ),
      );
    }

    if (questionId == 10019005 && question.id == 2) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              for (var index = 0; index < options.length; index += 2)
                TableRow(children: [
                  options[index],
                  if (index + 1 < options.length)
                    options[index + 1]
                  else
                    const SizedBox.shrink(),
                ]),
            ],
          ),
        ),
      );
    }

    if (questionId == 10019003 && question.id == 3) {
      return _labelledWoundRow(
        label: checkbox.getTitleWidget(context, question),
        labelWidth: 174,
        control: LayoutBuilder(
          builder: (context, constraints) {
            final columns = (constraints.maxWidth / 105).floor().clamp(1, 3);
            final width = constraints.maxWidth / columns;
            return Wrap(
              children: [
                for (var index = 0; index < options.length; index++)
                  SizedBox(
                    width: index == 3 && columns > 1 ? 2 * width : width,
                    child: options[index],
                  ),
              ],
            );
          },
        ),
      );
    }

    if (_usesCompactIntegumentaryStatus) {
      final labelStyle = FormBuilderTextStyle.htmlTextStyle(false);
      labelStyle['body']!.margin = Margins.zero;
      return _labelledWoundRow(
        label: _isSkilledNursingIntegumentary
            ? Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: Html(data: question.title, style: labelStyle),
              )
            : checkbox.getTitleWidget(context, question),
        labelWidth: _isSkilledNursingIntegumentary ? 88 : 130,
        minInlineWidth: _isSkilledNursingIntegumentary ? 480 : 560,
        alignment: _isSkilledNursingIntegumentary
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        control: Wrap(
          spacing: _isSkilledNursingIntegumentary ? 0 : 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: options,
        ),
      );
    }

    return checkbox;
  }

  Widget _labelledWoundRow({
    required Widget label,
    required double labelWidth,
    required Widget control,
    double minInlineWidth = 440,
    CrossAxisAlignment alignment = CrossAxisAlignment.start,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < minInlineWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, control],
          );
        }
        return Row(
          crossAxisAlignment: alignment,
          children: [
            SizedBox(width: labelWidth, child: label),
            Expanded(child: control),
          ],
        );
      },
    );
  }
}
