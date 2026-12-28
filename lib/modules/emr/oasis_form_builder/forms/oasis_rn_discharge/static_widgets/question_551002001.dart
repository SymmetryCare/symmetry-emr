import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

class Question551002001 extends StatelessWidget {
  const Question551002001({super.key, required this.questionWrapper});

  final QuestionWrapper questionWrapper;

  static const _optionHeadings = [
    'No assistance needed - patient is independent or does not have needs in this area',
    'Non-agency caregiver(s) currently provide assistance',
    'Non-agency caregiver(s) need training/supportive services to provide assistance',
    'Non-agency caregiver(s) are not likely to provide assistance OR it is unclear if they will provide assistance',
    'Assistance needed, but no non-agency caregiver(s) available',
  ];

  @override
  Widget build(BuildContext context) {
    final fontSize = FormBuilderTextStyle.bold10Style.fontSize!;
    final textScale = MediaQuery.textScalerOf(context).scale(fontSize) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 740 * textScale;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Row(
                children: [
                  for (final heading in [
                    'Type of Assistance',
                    ..._optionHeadings
                  ])
                    Expanded(child: _heading(heading, centered: true)),
                ],
              )
            else
              _heading('Type of Assistance'),
            for (final wrapper
                in questionWrapper.subQuestionWrappers.take(4)) ...[
              const Divider(),
              _buildRow(wrapper, wide: wide),
            ],
          ],
        );
      },
    );
  }

  Widget _heading(String text, {bool centered = false}) => Text(
        text,
        style: FormBuilderTextStyle.bold10Style,
        textAlign: centered ? TextAlign.center : TextAlign.start,
      );

  Widget _buildRow(SubQuestionWrapper wrapper, {required bool wide}) {
    return ChangeNotifierProvider.value(
      value: wrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, wrapper, _) {
          final question = wrapper.subQuestion;
          final title = TitleDescription(title: question.title);
          Widget radio(int index) => StaticRadioElement(
                subQueWrapper: wrapper,
                optionIndex: question.options[index].index,
              );
          if (wide) {
            return Row(
              children: [
                Expanded(child: title),
                for (var i = 0; i < _optionHeadings.length; i++)
                  Expanded(child: Center(child: radio(i))),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              title,
              for (var i = 0; i < _optionHeadings.length; i++)
                Row(
                  children: [
                    radio(i),
                    Expanded(
                      child: Text(
                        _optionHeadings[i],
                        style: FormBuilderTextStyle.normal10style,
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
