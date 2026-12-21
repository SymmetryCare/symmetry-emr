import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_button_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_upload_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question10001008 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question10001008({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final subQuestionWrappers = questionWrapper.subQuestionWrappers;
    if (questionWrapper.question.id == 10001008) {
      return _buildRnConsent(subQuestionWrappers);
    }
    return Column(
      spacing: 20.h,
      children: [
        TitleDescription(
          title: subQuestionWrappers[0].subQuestion.description,
        ),
        Row(
          children: [
            Expanded(
                flex: Responsive.isMobile(context) ? 2 : 1,
                child: StaticButtonWidget(
                    subQuestionWrapper: subQuestionWrappers[1])),
            Responsive.isMobile(context)
                ? Container()
                : Expanded(
                    child: sbh(0),
                  ),
          ],
        ),
        StaticUploadWidget(subQuestionWrapper: subQuestionWrappers[2]),
        TitleDescription(
          title: subQuestionWrappers[3].subQuestion.description,
        ),
        TitleDescription(
          title: subQuestionWrappers[4].subQuestion.description,
        ),
        StaticUploadWidget(subQuestionWrapper: subQuestionWrappers[5]),
        Row(
          children: [
            Expanded(
                child: StaticTextFieldWidget(
                    subQuestionWrapper: subQuestionWrappers[6])),
            Responsive.isMobile(context)
                ? Container()
                : Expanded(
                    child: sbh(0),
                  ),
          ],
        ),
        Responsive.isMobile(context)
            ? Column(
                spacing: 20,
                children: [
                  StaticDropdownWidget(
                    subQuestionWrapper: subQuestionWrappers[7],
                  ),
                  StaticDateTimeFieldElement(
                    subQuestionWrapper: subQuestionWrappers[8],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: StaticDropdownWidget(
                      subQuestionWrapper: subQuestionWrappers[7],
                    ),
                  ),
                  Expanded(
                    child: StaticDateTimeFieldElement(
                      subQuestionWrapper: subQuestionWrappers[8],
                    ),
                  ),
                ],
              ),
        Row(
          children: [
            Expanded(
                child: StaticTextFieldWidget(
                    subQuestionWrapper: subQuestionWrappers[9])),
            Responsive.isMobile(context)
                ? Container()
                : Expanded(
                    child: sbh(0),
                  ),
          ],
        ),
      ],
    );
  }

  Widget _buildRnConsent(List<SubQuestionWrapper> questions) {
    final relationship = questions[7];
    final date = questions[8];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 34,
      children: [
        _ConsentLabel(questions[0].subQuestion.description),
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 9, left: 5),
          child: StaticButtonWidget(
            subQuestionWrapper: questions[1],
            compact: true,
          ),
        ),
        StaticUploadWidget(subQuestionWrapper: questions[2], compact: true),
        _ConsentLabel(questions[3].subQuestion.description),
        _ConsentLabel(questions[4].subQuestion.description),
        StaticUploadWidget(subQuestionWrapper: questions[5], compact: true),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            _representativeTextField(questions[6]),
            Wrap(
              spacing: 21,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ConsentField(
                  title: relationship.subQuestion.title,
                  labelWidth: 280,
                  fieldWidth: 344,
                  field: ChangeNotifierProvider.value(
                    value: relationship,
                    child: Consumer<SubQuestionWrapper>(
                      builder: (context, wrapper, _) => StaticDropdownElement(
                        subQuestionWrapper: wrapper,
                        compact: true,
                        onChanged: (option) => wrapper.setOption(option!.index),
                      ),
                    ),
                  ),
                ),
                _ConsentField(
                  title: date.subQuestion.title,
                  labelWidth: 40,
                  fieldWidth: 344,
                  field: StaticDateTimeFieldElement(
                    subQuestionWrapper: date,
                    compact: true,
                  ),
                ),
              ],
            ),
            _representativeTextField(questions[9]),
          ],
        ),
      ],
    );
  }

  Widget _representativeTextField(SubQuestionWrapper wrapper) {
    final question = wrapper.subQuestion;
    return _ConsentField(
      title: question.title,
      labelWidth: 280,
      fieldWidth: 344,
      field: ChangeNotifierProvider.value(
        value: wrapper,
        child: Consumer<SubQuestionWrapper>(
          builder: (context, wrapper, _) => StaticTextFieldElement(
            option: wrapper.subQuestion.options.first,
            subQuestion: wrapper.subQuestion,
            onUpdate: wrapper.updateTextFieldValue,
            compact: true,
          ),
        ),
      ),
    );
  }
}

class _ConsentLabel extends StatelessWidget {
  const _ConsentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = FormBuilderTextStyle.htmlTextStyle(false);
    style['body']!.margin = Margins.zero;
    return Html(data: text, style: style);
  }
}

class _ConsentField extends StatelessWidget {
  const _ConsentField({
    required this.title,
    required this.labelWidth,
    required this.fieldWidth,
    required this.field,
  });

  final String title;
  final double labelWidth;
  final double fieldWidth;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(width: labelWidth, child: _ConsentLabel(title)),
        SizedBox(width: fieldWidth, child: field),
      ],
    );
  }
}

class StaticDateTimeFieldElement extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final bool compact;
  final bool separateFields;
  final double? separateFieldPadding;

  const StaticDateTimeFieldElement({
    super.key,
    required this.subQuestionWrapper,
    this.compact = false,
    this.separateFields = false,
    this.separateFieldPadding,
  });

  @override
  Widget build(BuildContext context) {
    final fieldStyle = compact
        ? FormBuilderTextStyle.normal10style.copyWith(fontSize: 15)
        : FormBuilderTextStyle.normal10style;
    final hintStyle = fieldStyle.copyWith(
      fontSize: separateFields ? fieldStyle.fontSize : (compact ? 15 : 10.sp),
      fontWeight: FontWeight.w400,
      color: AppColors.hintGreyColor,
    );
    final contentPadding = compact
        ? const EdgeInsets.symmetric(horizontal: 6, vertical: 11)
        : const EdgeInsets.symmetric(horizontal: 10, vertical: 10);
    final questionId =
        separateFields ? context.read<QuestionWrapper?>()?.question.id : null;
    final alignIncidentFields = questionId == 681118002 || questionId == 681119001;
    return !compact && !separateFields && Responsive.isMobile(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TitleDescription(title: subQuestionWrapper.subQuestion.title),
              ChangeNotifierProvider<SubQuestionWrapper>.value(
                value: subQuestionWrapper,
                child: Consumer<SubQuestionWrapper>(
                  builder: (BuildContext context,
                      SubQuestionWrapper subQuestionWrapper, Widget? child) {
                    final option = subQuestionWrapper.subQuestion.options.first;
                    DateTime? oldDate = DateTime.tryParse(option.value);
                    print(oldDate);
                    return Container(
                      decoration: BoxDecoration(
                          border: Border.all(
                              color: AppColors.textFieldBorderColor, width: 1),
                          borderRadius: BorderRadius.circular(5.r),
                          color: Colors.white),
                      padding: EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: Responsive.isMobile(context) ? 5 : 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.tryParse(option.value),
                                  firstDate: DateTime(1000),
                                  lastDate: DateTime(5000),
                                );
                                if (date != null) {
                                  if (oldDate == null) {
                                    subQuestionWrapper.updateTextFieldValue(
                                        option.index, date.toIso8601String());
                                  } else {
                                    oldDate = oldDate!.copyWith(
                                      day: date.day,
                                      month: date.month,
                                      year: date.year,
                                    );
                                    subQuestionWrapper.updateTextFieldValue(
                                        option.index,
                                        oldDate!.toIso8601String());
                                  }
                                }
                              },
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AbsorbPointer(
                                      absorbing: true,
                                      child: TextFormField(
                                        key: UniqueKey(),
                                        initialValue: oldDate == null
                                            ? null
                                            : DateFormat('MM/dd/yyyy')
                                                .format(oldDate),
                                        readOnly: true,
                                        decoration: InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 10),
                                          hintStyle: FormBuilderTextStyle
                                              .normal10style
                                              .copyWith(
                                                  fontWeight: FontWeight.w400,
                                                  color:
                                                      AppColors.hintGreyColor),
                                          hintText: "MM-DD-YYYY",
                                        ),
                                        style:
                                            FormBuilderTextStyle.normal10style,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_month,
                                    color: AppColors.textGreyColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final timeOfDay = await showTimePicker(
                                  context: context,
                                  initialTime: oldDate == null
                                      ? TimeOfDay.now()
                                      : TimeOfDay.fromDateTime(oldDate!),
                                );
                                if (timeOfDay != null) {
                                  if (oldDate == null) {
                                    oldDate = DateTime.now().copyWith(
                                      hour: timeOfDay.hour,
                                      minute: timeOfDay.minute,
                                    );
                                    subQuestionWrapper.updateTextFieldValue(
                                        option.index,
                                        oldDate!.toIso8601String());
                                  } else {
                                    oldDate = oldDate!.copyWith(
                                      hour: timeOfDay.hour,
                                      minute: timeOfDay.minute,
                                    );
                                    subQuestionWrapper.updateTextFieldValue(
                                        option.index,
                                        oldDate!.toIso8601String());
                                  }
                                }
                              },
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AbsorbPointer(
                                      absorbing: true,
                                      child: TextFormField(
                                        key: UniqueKey(),
                                        initialValue: oldDate == null
                                            ? null
                                            : DateFormat('hh:mm:ss a')
                                                .format(oldDate!),
                                        readOnly: true,
                                        decoration: InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 10),
                                          hintStyle: FormBuilderTextStyle
                                              .normal10style
                                              .copyWith(
                                                  fontWeight: FontWeight.w400,
                                                  color:
                                                      AppColors.hintGreyColor),
                                          hintText: "HH:MM:SS AM/PM",
                                        ),
                                        style:
                                            FormBuilderTextStyle.normal10style,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.timer_outlined,
                                    color: AppColors.textGreyColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          )
        : Row(
            children: [
              if (!compact && !separateFields)
                Expanded(
                  flex: 4,
                  child: TitleDescription(
                      title: subQuestionWrapper.subQuestion.title),
                ),
              Expanded(
                flex: 5,
                child: ChangeNotifierProvider<SubQuestionWrapper>.value(
                  value: subQuestionWrapper,
                  child: Consumer<SubQuestionWrapper>(
                    builder: (BuildContext context,
                        SubQuestionWrapper subQuestionWrapper, Widget? child) {
                      final option =
                          subQuestionWrapper.subQuestion.options.first;
                      DateTime? oldDate = DateTime.tryParse(option.value);
                      print(oldDate);
                      return Container(
                        decoration: separateFields
                            ? null
                            : BoxDecoration(
                                border: Border.all(
                                  color: AppColors.textFieldBorderColor,
                                  width: 1,
                                ),
                                borderRadius:
                                    BorderRadius.circular(compact ? 6 : 5.r),
                                color: Colors.white,
                              ),
                        padding: separateFields
                            ? EdgeInsets.zero
                            : const EdgeInsets.symmetric(horizontal: 5),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final stacked =
                                (compact && constraints.maxWidth < 310) ||
                                (separateFields && constraints.maxWidth < 300);
                            return Flex(
                              direction:
                                  stacked ? Axis.vertical : Axis.horizontal,
                              crossAxisAlignment: stacked
                                  ? CrossAxisAlignment.stretch
                                  : CrossAxisAlignment.center,
                              spacing: separateFields
                                  ? 16
                                  : (compact && !stacked ? 6 : 0),
                              children: [
                                Expanded(
                                  flex: stacked
                                      ? 0
                                      : (compact || separateFields ? 10 : 1),
                                  child: InkWell(
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate:
                                            DateTime.tryParse(option.value),
                                        firstDate: DateTime(1000),
                                        lastDate: DateTime(5000),
                                      );
                                      if (date != null) {
                                        if (oldDate == null) {
                                          subQuestionWrapper
                                              .updateTextFieldValue(
                                                  option.index,
                                                  date.toIso8601String());
                                        } else {
                                          oldDate = oldDate!.copyWith(
                                            day: date.day,
                                            month: date.month,
                                            year: date.year,
                                          );
                                          subQuestionWrapper
                                              .updateTextFieldValue(
                                                  option.index,
                                                  oldDate!.toIso8601String());
                                        }
                                      }
                                    },
                                    child: _frameField(Row(
                                      children: [
                                        Expanded(
                                          child: _fieldValue(
                                            value: oldDate == null
                                                ? null
                                                : DateFormat('MM/dd/yyyy')
                                                    .format(oldDate!),
                                            hint: 'MM-DD-YYYY',
                                            style: fieldStyle,
                                            hintStyle: hintStyle,
                                            contentPadding: contentPadding,
                                            textAlign: alignIncidentFields
                                                ? TextAlign.left
                                                : null,
                                          ),
                                        ),
                                        Icon(
                                          Icons.calendar_month,
                                          size: compact ? 20 : null,
                                          color: AppColors.textGreyColor,
                                        ),
                                      ],
                                    )),
                                  ),
                                ),
                                Expanded(
                                  flex: stacked
                                      ? 0
                                      : (compact || separateFields ? 13 : 1),
                                  child: InkWell(
                                    onTap: () async {
                                      final timeOfDay = await showTimePicker(
                                        context: context,
                                        initialTime: oldDate == null
                                            ? TimeOfDay.now()
                                            : TimeOfDay.fromDateTime(oldDate!),
                                      );
                                      if (timeOfDay != null) {
                                        if (oldDate == null) {
                                          oldDate = DateTime.now().copyWith(
                                            hour: timeOfDay.hour,
                                            minute: timeOfDay.minute,
                                          );
                                          subQuestionWrapper
                                              .updateTextFieldValue(
                                                  option.index,
                                                  oldDate!.toIso8601String());
                                        } else {
                                          oldDate = oldDate!.copyWith(
                                            hour: timeOfDay.hour,
                                            minute: timeOfDay.minute,
                                          );
                                          subQuestionWrapper
                                              .updateTextFieldValue(
                                                  option.index,
                                                  oldDate!.toIso8601String());
                                        }
                                      }
                                    },
                                    child: _frameField(Row(
                                      children: [
                                        Expanded(
                                          child: _fieldValue(
                                            value: oldDate == null
                                                ? null
                                                : DateFormat('hh:mm:ss a')
                                                    .format(oldDate!),
                                            hint: 'HH:MM:SS AM/PM',
                                            style: fieldStyle,
                                            hintStyle: hintStyle,
                                            contentPadding: contentPadding,
                                            textAlign: alignIncidentFields
                                                ? TextAlign.left
                                                : null,
                                          ),
                                        ),
                                        Icon(
                                          Icons.timer_outlined,
                                          size: compact ? 20 : null,
                                          color: AppColors.textGreyColor,
                                        ),
                                      ],
                                    )),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              )
            ],
          );
  }

  Widget _fieldValue({
    required String? value,
    required String hint,
    required TextStyle style,
    required TextStyle hintStyle,
    required EdgeInsets contentPadding,
    TextAlign? textAlign,
  }) {
    if (separateFields) {
      return Semantics(
        textField: true,
        readOnly: true,
        child: Text(
          value ?? hint,
          style: value == null ? hintStyle : style,
          textAlign: textAlign,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return AbsorbPointer(
      absorbing: true,
      child: TextFormField(
        key: UniqueKey(),
        initialValue: value,
        readOnly: true,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: contentPadding,
          hintStyle: hintStyle,
          hintText: hint,
        ),
        style: style,
      ),
    );
  }

  Widget _frameField(Widget field) {
    if (!separateFields) return field;

    return Container(
      height: 31,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.textFieldBorderColor),
        borderRadius: BorderRadius.circular(5.r),
        color: Colors.white,
      ),
      padding: EdgeInsets.symmetric(horizontal: separateFieldPadding ?? 5.w),
      child: field,
    );
  }
}

class TimeTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    StringBuffer formatted = StringBuffer();

    for (int i = 0; i < digitsOnly.length && i < 6; i++) {
      formatted.write(digitsOnly[i]);
      if (i == 1 || i == 3) {
        formatted.write(':');
      }
    }

    final newText = formatted.toString();
    final selectionIndex = newText.length;

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: selectionIndex),
    );
  }
}
