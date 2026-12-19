import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

class Question701124003 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question701124003({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    final measurements = questionWrapper.subQuestionWrappers.first;
    return Wrap(
      spacing: 28,
      runSpacing: 8,
      children: [
        for (final option in measurements.subQuestion.options)
          _labelledField(
            label: _optionLabel(option),
            labelWidth: 82,
            fieldWidth: 148,
            field: _textField(measurements, option),
          ),
      ],
    );
  }
}

class PhysicianDmeDetails extends StatelessWidget {
  const PhysicianDmeDetails({super.key, required this.questionWrapper});

  final QuestionWrapper questionWrapper;

  @override
  Widget build(BuildContext context) {
    final groups = questionWrapper.subQuestionWrappers;
    final date = StaticDateFieldWidget(subQuestionWrapper: groups[0]);
    final doctor = StaticDropdownWidget(subQuestionWrapper: groups[1]);
    return ListenableBuilder(
      listenable: questionWrapper,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth =
              constraints.maxWidth >= 480 ? constraints.maxWidth * .42 : 166.0;
          return Column(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _labelledField(
                label: date.getTitleWidget(context, groups[0].subQuestion),
                labelWidth: labelWidth,
                fieldWidth: 166,
                field: date.getOptionsWidgets(context, groups[0], false).single,
              ),
              _labelledField(
                label: doctor.getTitleWidget(context, groups[1].subQuestion),
                labelWidth: labelWidth,
                fieldWidth: 206,
                field: doctor.getOptionsWidgets(context, groups[1]).single,
              ),
              for (final option in groups[2].subQuestion.options)
                _labelledField(
                  label: _optionLabel(option),
                  labelWidth: labelWidth,
                  fieldWidth: 148,
                  field: _textField(groups[2], option),
                ),
            ],
          );
        },
      ),
    );
  }
}

Widget _labelledField({
  required Widget label,
  required double labelWidth,
  required double fieldWidth,
  required Widget field,
}) =>
    Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        SizedBox(width: labelWidth, child: label),
        SizedBox(width: fieldWidth, child: field),
      ],
    );

Widget _optionLabel(StaticOptionModel option) => Html(
      data: option.label,
      shrinkWrap: true,
      style: FormBuilderTextStyle.enableDisableHtmlStyle(true),
    );

Widget _textField(SubQuestionWrapper group, StaticOptionModel option) =>
    StaticTextFieldElement(
      option: option,
      subQuestion: group.subQuestion,
      onUpdate: group.updateTextFieldValue,
    );
