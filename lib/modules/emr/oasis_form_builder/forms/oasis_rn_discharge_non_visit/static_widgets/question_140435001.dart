import 'package:flutter/material.dart';


import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question140435001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140435001({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    if (const {140435001, 551007001}.contains(questionWrapper.question.id)) {
      return LayoutBuilder(
        builder: (context, constraints) {
          // The full-width row uses three ScreenUtil-scaled radio controls.
          final wideLayoutMinWidth =
              (3 * (3 * (15.w + 2.w) + 100)).clamp(760.0, double.infinity);
          return constraints.maxWidth >= wideLayoutMinWidth
              ? _buildWideTable()
              : _buildCompactTable(constraints.maxWidth);
        },
      );
    }
    return _buildWideTable();
  }

  Widget _buildWideTable() {
    return Column(
      children: [
        sbh(20),
        Row(
          children: [
            Expanded(
              child: Text(
                "Plan/Intervention",
                style: FormBuilderTextStyle.bold10Style,
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "No",
                      style: FormBuilderTextStyle.bold10Style,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      "Yes",
                      style: FormBuilderTextStyle.bold10Style,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Text(
                "Not Applicable",
                style: FormBuilderTextStyle.bold10Style,
              ),
            ),
          ],
        ),
        const Divider(),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Text("↓ Check only one box in each row ↓")],
        ),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[0]),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[1]),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[2]),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[3]),
        _getDivider(),
        _getRow(questionWrapper.subQuestionWrappers[4]),
        _getDivider(),
      ],
    );
  }

  Widget _buildCompactTable(double width) {
    final stacked = width < 540;
    final choiceWidth = stacked
        ? (width / 3).floorToDouble().clamp(60.0, double.infinity).toDouble()
        : (width * .085).clamp(64.0, 78.0).toDouble();
    final planWidth = width * .32;

    Widget choices(List<Widget> items) => Wrap(
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final item in items)
              SizedBox(
                width: choiceWidth,
                child: Align(alignment: Alignment.centerLeft, child: item),
              ),
          ],
        );

    Widget row(Widget plan, Widget responses, Widget notice) {
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [plan, responses, notice],
        );
      }
      return Row(
        children: [
          SizedBox(
            width: planWidth,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: plan,
            ),
          ),
          responses,
          Expanded(child: notice),
        ],
      );
    }

    Widget heading(String text) =>
        Text(text, style: FormBuilderTextStyle.bold10Style);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sbh(20),
        row(
          heading('Plan/Intervention'),
          choices([
            heading('No'),
            heading('Yes'),
            if (stacked) heading('Not Applicable'),
          ]),
          stacked ? const SizedBox.shrink() : heading('Not Applicable'),
        ),
        _getDivider(),
        const Text(
          '↓ Check only one box in each row ↓',
          textAlign: TextAlign.center,
        ),
        _getDivider(),
        for (final wrapper in questionWrapper.subQuestionWrappers) ...[
          ListenableBuilder(
            listenable: wrapper,
            builder: (context, _) {
              final question = wrapper.subQuestion;
              return row(
                Text(question.title, style: FormBuilderTextStyle.normal10style),
                choices([
                  for (final option in question.options)
                    StaticRadioElement(
                      subQueWrapper: wrapper,
                      optionIndex: option.index,
                      compact: true,
                      tightLabel: true,
                    ),
                ]),
                Text(
                  question.notice ?? '',
                  style: FormBuilderTextStyle.normal10style,
                ),
              );
            },
          ),
          _getDivider(),
        ],
      ],
    );
  }

  Widget _getDivider() {
    return const Divider();
  }

  Widget _getRow(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          final subQuestion = subQuestionWrapper.subQuestion;
          return Row(
            children: [
              Expanded(
                child: Text(subQuestionWrapper.subQuestion.title,style: FormBuilderTextStyle.normal10style,),
              ),
              Expanded(
                child: _getRadioButtonRow(subQuestionWrapper),
              ),
              if (subQuestion.notice != null)
                Expanded(
                  child: Text(
                    subQuestion.notice!,
                    style: FormBuilderTextStyle.normal10style,
                  ),
                )
            ],
          );
        },
      ),
    );
  }

  Widget _getRadioButtonRow(SubQuestionWrapper subQuestionWrapper) {
    final options = subQuestionWrapper.subQuestion.options;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        StaticRadioElement(
            subQueWrapper: subQuestionWrapper, optionIndex: options[0].index),
        StaticRadioElement(
            subQueWrapper: subQuestionWrapper, optionIndex: options[1].index),
        StaticRadioElement(
            subQueWrapper: subQuestionWrapper, optionIndex: options[2].index),
      ],
    );
  }
}
