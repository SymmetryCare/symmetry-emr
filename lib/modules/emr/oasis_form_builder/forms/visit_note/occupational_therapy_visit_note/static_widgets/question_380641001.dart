import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question380641001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question380641001({super.key, required this.questionWrapper});

  bool get _useVisitNoteLayout => questionWrapper.question.id == 380641001;

  @override
  Widget build(BuildContext context) {
    if (!_useVisitNoteLayout) return _buildTable(context);
    return LayoutBuilder(
      builder: (context, constraints) => _buildTable(
        context,
        stacked: constraints.maxWidth < 780,
      ),
    );
  }

  Widget _buildTable(BuildContext context, {bool stacked = false}) {
    final groups = questionWrapper.subQuestionWrappers;
    final isMobile = Responsive.isMobile(context);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(left: _useVisitNoteLayout ? 12 : 0),
          child: StaticCheckBoxWidget(subQuestionWrapper: groups[0]),
        ),
        sbh(10),
        _header(stacked: stacked),
        if (_useVisitNoteLayout) const SizedBox(height: 6),
        _testRow(groups[1], isMobile, stacked: stacked, label: 'Total Score  '),
        _testRow(groups[2], isMobile, stacked: stacked, unit: 'seconds'),
        _testRow(groups[3], isMobile,
            stacked: stacked, label: 'Total Score  ', resultWidth: 120),
        _testRow(groups[4], isMobile,
            stacked: stacked, label: 'Total Score  ', resultWidth: 120),
        _testRow(groups[5], isMobile, stacked: stacked, unit: '  %'),
        _otherRow(groups[6], isMobile, stacked: stacked),
        _otherRow(groups[7], isMobile, stacked: stacked),
      ],
    );
  }

  Widget _header({required bool stacked}) {
    final style = FormBuilderTextStyle.bold10Style;
    final labels = [
      Text('Test/Scale', style: style),
      Text(
        'Results',
        textAlign: _useVisitNoteLayout ? TextAlign.start : TextAlign.center,
        style: style,
      ),
      Text('Interpretation/Comments',
          textAlign: TextAlign.center, style: style),
    ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.textFieldBorderColor),
      ),
      margin: _useVisitNoteLayout
          ? const EdgeInsets.symmetric(horizontal: 10)
          : null,
      padding: _useVisitNoteLayout
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 7)
          : EdgeInsets.symmetric(horizontal: 5.w, vertical: 8.h),
      child: !_useVisitNoteLayout
          ? Row(children: [for (final label in labels) Expanded(child: label)])
          : stacked
              ? SizedBox(
                  width: double.infinity,
                  child: Wrap(spacing: 16, runSpacing: 4, children: labels),
                )
              : _columns([
                  labels[0],
                  Padding(
                    padding: const EdgeInsets.only(left: 84),
                    child: labels[1],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 42),
                    child: Center(child: labels[2]),
                  ),
                ]),
    );
  }

  Widget _testRow(
    SubQuestionWrapper group,
    bool isMobile, {
    required bool stacked,
    String label = '',
    String unit = '',
    double resultWidth = 96,
  }) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: group,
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
          final labelText = Text(
            label,
            style: FormBuilderTextStyle.normal10style,
            textAlign: _useVisitNoteLayout ? TextAlign.start : TextAlign.end,
          );
          final unitText =
              Text(unit, style: FormBuilderTextStyle.normal10style);
          final result = _field(wrapper, subQuestion.options.first);
          final comments = _comments(context, wrapper);
          if (_useVisitNoteLayout) {
            return _visitNoteRow(
              [
                title,
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 250;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (narrow && label.isNotEmpty) labelText,
                        Row(
                          children: [
                            if (!narrow) SizedBox(width: 84, child: labelText),
                            Flexible(
                                child: SizedBox(
                                    width: resultWidth, child: result)),
                            if (unit.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              unitText,
                            ],
                          ],
                        ),
                      ],
                    );
                  },
                ),
                comments,
              ],
              stacked: stacked,
            );
          }
          return _legacyRow(
            spacing: isMobile ? 8 : 50.w,
            flex: isMobile ? const [4, 7, 6] : const [1, 1, 1],
            cells: [
              title,
              Row(
                spacing: 10,
                children: [
                  if (isMobile && label.isEmpty)
                    sbw(0)
                  else
                    Expanded(child: label.isEmpty ? sbw(0) : labelText),
                  Expanded(flex: 2, child: result),
                  if (isMobile && unit.isEmpty)
                    sbw(0)
                  else
                    Expanded(child: unit.isEmpty ? sbw(0) : unitText),
                ],
              ),
              comments,
            ],
          );
        },
      ),
    );
  }

  Widget _otherRow(
    SubQuestionWrapper group,
    bool isMobile, {
    required bool stacked,
  }) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: group,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, child) {
          final options = wrapper.subQuestion.options;
          final title =
              Text('Other: ', style: FormBuilderTextStyle.normal10style);
          final name = _field(wrapper, options.first);
          final result = _field(wrapper, options[1]);
          final comments = _comments(context, wrapper);
          if (_useVisitNoteLayout) {
            return _visitNoteRow(
              [
                Row(
                  spacing: 4,
                  children: [
                    title,
                    Flexible(child: SizedBox(width: 220, child: name))
                  ],
                ),
                Padding(
                  padding: EdgeInsets.only(left: stacked ? 0 : 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(width: 220, child: result),
                  ),
                ),
                comments,
              ],
              stacked: stacked,
            );
          }
          return _legacyRow(
            spacing: isMobile ? 8 : 50.w,
            flex: const [1, 1, 1],
            cells: [
              Row(children: [title, Expanded(child: name)]),
              result,
              comments,
            ],
          );
        },
      ),
    );
  }

  Widget _columns(List<Widget> cells) {
    return Row(
      spacing: 12,
      children: [
        Expanded(flex: 32, child: cells[0]),
        Expanded(flex: 42, child: cells[1]),
        Expanded(flex: 26, child: cells[2]),
      ],
    );
  }

  Widget _visitNoteRow(List<Widget> cells, {required bool stacked}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: cells,
                )
              : _columns(cells),
        ),
        Divider(height: 1, indent: 16, endIndent: stacked ? 16 : 58),
      ],
    );
  }

  Widget _legacyRow({
    required List<Widget> cells,
    required List<int> flex,
    required double spacing,
  }) {
    return Column(
      children: [
        sbh(30),
        Row(
          spacing: spacing,
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(flex: flex[i], child: cells[i]),
          ],
        ),
        const Divider(height: 20),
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

  Widget _comments(BuildContext context, SubQuestionWrapper wrapper) {
    final edit = IconButton(
      onPressed: () {
        PopupHandler.showPopup(context, 'TEXTFIELDPOPUP', (newValue) {
          wrapper.updateTextFieldValue(1, newValue);
        });
      },
      icon: const Icon(Icons.edit_outlined),
      color: AppColors.primaryAppLightColor,
      iconSize: 22,
    );
    final field = _field(wrapper, wrapper.subQuestion.options.last);
    return Row(
      children: [
        Expanded(child: field),
        if (_useVisitNoteLayout) SizedBox(width: 42, child: edit) else edit,
      ],
    );
  }
}
