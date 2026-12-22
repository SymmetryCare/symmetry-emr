import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question20059001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question20059001({super.key, required this.questionWrapper});

  bool get _isPhysicalTherapyVisitNote =>
      questionWrapper.question.id == 370625001;

  @override
  Widget build(BuildContext context) {
    if (_isPhysicalTherapyVisitNote) {
      return LayoutBuilder(
        builder: (context, constraints) => _buildRows(
          context,
          stacked: constraints.maxWidth < 850,
        ),
      );
    }
    return _buildRows(context);
  }

  Widget _buildRows(BuildContext context, {bool stacked = false}) {
    final rows = questionWrapper.subQuestionWrappers;
    Widget testRow(
      int index, {
      List<String> label = const [],
      List<String> hint = const [],
    }) =>
        _getRow(context, rows[index],
            label: label, hint: hint, stacked: stacked);

    return Column(
      children: [
        _buildHeader(stacked: stacked),
        testRow(0, hint: ["seconds"]),
        testRow(1, hint: ["/28"]),
        testRow(2, label: ["Total Score"]),
        testRow(3, label: ["Total Score"], hint: ["/56"]),
        testRow(4, label: [
          "Position # 1",
          "Position # 2",
          "Position # 3",
          "Position # 4",
        ], hint: [
          "/30",
          "/30",
          "/30",
          "/30",
        ]),
        testRow(5, hint: ["inches"]),
        testRow(6, hint: ["%"]),
        testRow(7, hint: ["24"]),
        testRow(8, label: [
          "2 Minute",
          "6 Minute",
          "PRE Rating Borg:",
          "Dyspnea",
        ], hint: [
          "ft",
          "ft",
          "/20",
          "/10",
        ]),
        _getRow2(context, rows[9], stacked: stacked),
        _getRow2(context, rows[10], stacked: stacked),
      ],
    );
  }

  Widget _buildHeader({required bool stacked}) {
    final headingStyle = FormBuilderTextStyle.bold10Style;
    final labels = [
      Text('Test/Scale', style: headingStyle),
      Text(
        'Results',
        textAlign:
            _isPhysicalTherapyVisitNote ? TextAlign.start : TextAlign.center,
        style: headingStyle,
      ),
      Text(
        'Interpretation/Comments',
        textAlign: TextAlign.center,
        style: headingStyle,
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.textFieldBorderColor),
      ),
      padding: _isPhysicalTherapyVisitNote
          ? EdgeInsets.symmetric(horizontal: stacked ? 12 : 22, vertical: 5)
          : EdgeInsets.symmetric(horizontal: 5.w, vertical: 8.h),
      child: !_isPhysicalTherapyVisitNote
          ? Row(children: [
              Expanded(child: labels[0]),
              Expanded(child: labels[1]),
              Expanded(child: labels[2]),
            ])
          : stacked
              ? SizedBox(
                  width: double.infinity,
                  child: Wrap(spacing: 20, runSpacing: 6, children: labels),
                )
              : _visitNoteColumns([
                  labels[0],
                  Padding(
                    padding: const EdgeInsets.only(left: 124),
                    child: labels[1],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 42),
                    child: Center(child: labels[2]),
                  ),
                ]),
    );
  }

  Widget _getRow(
    BuildContext context,
    SubQuestionWrapper subQuestionWrapper, {
    List<String> label = const [],
    List<String> hint = const [],
    required bool stacked,
  }) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, child) {
          final subQuestion = wrapper.subQuestion;
          final title = Text(
            subQuestion.title,
            style: FormBuilderTextStyle.bold10Style.copyWith(
              decoration: TextDecoration.underline,
              color: AppColors.primaryAppLightColor,
              fontWeight: FontWeight.bold,
            ),
          );
          final results = Column(
            spacing: _isPhysicalTherapyVisitNote ? 16 : 10.h,
            children: [
              for (final option
                  in subQuestion.options.take(subQuestion.options.length - 1))
                _result(
                  _field(wrapper, option),
                  label: label.isEmpty ? null : label[option.index],
                  unit: hint.isEmpty ? null : hint[option.index],
                  isMobile: isMobile,
                ),
            ],
          );
          final editButton = IconButton(
            onPressed: () {
              PopupHandler.showPopup(context, "TEXTFIELDPOPUP", (newValue) {
                wrapper.updateTextFieldValue(1, newValue);
              });
            },
            icon: const Icon(Icons.edit_outlined),
            color: AppColors.primaryAppLightColor,
            iconSize: 22,
          );
          final comments = Row(
            children: [
              Expanded(child: _field(wrapper, subQuestion.options.last)),
              if (_isPhysicalTherapyVisitNote)
                SizedBox(width: 42, child: editButton)
              else
                editButton,
            ],
          );
          if (_isPhysicalTherapyVisitNote) {
            return _visitNoteRow(
              [title, results, comments],
              stacked: stacked,
              alignment: subQuestion.options.length > 2
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              verticalPadding: 8,
            );
          }
          return Column(
            children: [
              sbh(isMobile ? 15 : 30),
              Row(
                spacing: isMobile ? 8 : 50.w,
                children: [
                  Expanded(flex: isMobile ? 4 : 1, child: title),
                  Expanded(flex: isMobile ? 7 : 1, child: results),
                  Expanded(flex: isMobile ? 5 : 1, child: comments),
                ],
              ),
              const Divider(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _result(
    Widget field, {
    required String? label,
    required String? unit,
    required bool isMobile,
  }) {
    final unitText =
        Text(unit ?? '', style: FormBuilderTextStyle.normal10style);
    if (_isPhysicalTherapyVisitNote) {
      final labelText =
          Text(label ?? '', style: FormBuilderTextStyle.normal10style);
      return LayoutBuilder(
        builder: (context, constraints) {
          final stackLabel = constraints.maxWidth < 290;
          final input = Row(
            children: [
              if (!stackLabel) ...[
                SizedBox(width: 112, child: labelText),
                const SizedBox(width: 12),
              ],
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 126),
                  child: field,
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(width: 54, child: unitText),
            ],
          );
          if (stackLabel && label != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [labelText, input],
            );
          }
          return input;
        },
      );
    }
    return Row(
      spacing: isMobile ? 5 : 15.w,
      children: [
        if (isMobile && label == null)
          sbw(0)
        else
          Expanded(
            child: label == null
                ? sbw(0)
                : Text(
                    label,
                    style: FormBuilderTextStyle.normal10style,
                    textAlign: TextAlign.end,
                  ),
          ),
        Expanded(flex: 2, child: field),
        if (isMobile && unit == null)
          sbw(0)
        else
          Expanded(child: unit == null ? sbw(0) : unitText),
      ],
    );
  }

  Widget _getRow2(
    BuildContext context,
    SubQuestionWrapper subQuestionWrapper, {
    required bool stacked,
  }) {
    final isMobile = Responsive.isMobile(context);
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, child) {
          final options = wrapper.subQuestion.options;
          final name = _field(wrapper, options.first);
          final result = _field(wrapper, options[1]);
          final comment = _field(wrapper, options.last);
          final title =
              Text('Other: ', style: FormBuilderTextStyle.bold10Style);
          if (_isPhysicalTherapyVisitNote) {
            final fields = [
              stacked ? name : _otherInput(name),
              stacked
                  ? result
                  : Padding(
                      padding: const EdgeInsets.only(left: 76),
                      child: _otherInput(result),
                    ),
              stacked
                  ? comment
                  : Padding(
                      padding: const EdgeInsets.only(right: 42),
                      child: comment,
                    ),
            ];
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    stacked ? 12 : 22,
                    12,
                    stacked ? 12 : 22,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      title,
                      if (stacked)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: fields,
                        )
                      else
                        _visitNoteColumns(fields),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
            );
          }
          return Column(
            children: [
              if (!isMobile) sbh(30),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: isMobile ? 10 : 50.w,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10.h,
                      children: [title, name],
                    ),
                  ),
                  Expanded(child: result),
                  Expanded(child: comment),
                ],
              ),
              const Divider(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _visitNoteRow(
    List<Widget> cells, {
    required bool stacked,
    required CrossAxisAlignment alignment,
    required double verticalPadding,
  }) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: stacked ? 12 : 22,
            vertical: verticalPadding,
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: cells,
                )
              : _visitNoteColumns(cells, alignment: alignment),
        ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _visitNoteColumns(
    List<Widget> cells, {
    CrossAxisAlignment alignment = CrossAxisAlignment.center,
  }) {
    return Row(
      crossAxisAlignment: alignment,
      spacing: 18,
      children: [
        Expanded(flex: 29, child: cells[0]),
        Expanded(flex: 41, child: cells[1]),
        Expanded(flex: 30, child: cells[2]),
      ],
    );
  }

  Widget _field(SubQuestionWrapper wrapper, StaticOptionModel option) {
    return StaticTextFieldElement(
      option: option,
      subQuestion: wrapper.subQuestion,
      onUpdate: wrapper.updateTextFieldValue,
    );
  }

  Widget _otherInput(Widget field) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 234),
        child: field,
      ),
    );
  }
}
