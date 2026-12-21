import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/date_formatter.dart';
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
          const doctorWidth = 206.0;
          const minLabelWidth = 166.0;
          final dobOptions = groups[0].subQuestion.options;
          final useCompactDob = dobOptions.length == 1 &&
              dobOptions.single.label.isEmpty &&
              (dobOptions.single.hint?.isEmpty ?? true);
          final availableWidth = constraints.maxWidth;
          final stackFields = availableWidth < minLabelWidth + doctorWidth;
          final labelWidth = stackFields
              ? availableWidth
              : (availableWidth * .43)
                  .clamp(minLabelWidth, 272.0)
                  .toDouble();
          final insuranceWidth = stackFields
              ? 260.0
              : (availableWidth - labelWidth).clamp(142.0, 260.0).toDouble();
          return Column(
            spacing: 17,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _labelledField(
                label: date.getTitleWidget(context, groups[0].subQuestion),
                labelWidth: labelWidth,
                fieldWidth: useCompactDob
                    ? 144
                    : (108 + 10.w).clamp(154.0, double.infinity).toDouble(),
                field: useCompactDob
                    ? _dobField(context, groups[0], dobOptions.single)
                    : date.getOptionsWidgets(context, groups[0], false).single,
              ),
              _labelledField(
                label: doctor.getTitleWidget(context, groups[1].subQuestion),
                labelWidth: labelWidth,
                fieldWidth: doctorWidth,
                field: doctor.getOptionsWidgets(context, groups[1]).single,
              ),
              for (final option in groups[2].subQuestion.options)
                _labelledField(
                  label: _optionLabel(option),
                  labelWidth: labelWidth,
                  fieldWidth: option.index == 3 || option.index == 4
                      ? insuranceWidth
                      : 142,
                  field: _textField(groups[2], option),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _dobField(
    BuildContext context,
    SubQuestionWrapper group,
    StaticOptionModel option,
  ) {
    final initialDate = DateTime.tryParse(option.value);
    final style = FormBuilderTextStyle.normal10style;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.textFieldBorderColor),
        borderRadius: BorderRadius.circular(5.r),
        color: Colors.white,
      ),
      padding: const EdgeInsets.only(left: 10, right: 20),
      child: InkWell(
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: initialDate,
            firstDate: DateTime(1000),
            lastDate: DateTime(5000),
          );
          if (date != null) {
            group.updateTextFieldValue(option.index, date.toIso8601String());
          }
        },
        child: Row(
          children: [
            Expanded(
              child: AbsorbPointer(
                child: TextFormField(
                  key: UniqueKey(),
                  initialValue:
                      initialDate == null ? null : formatDate(initialDate),
                  readOnly: true,
                  textAlign: TextAlign.left,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: Responsive.isDesktop(context) ? 10 : 15,
                    ),
                    hintText: 'MM-DD-YYYY',
                    hintStyle: style.copyWith(
                      fontWeight: FontWeight.w400,
                      color: AppColors.hintGreyColor,
                    ),
                  ),
                  style: style,
                ),
              ),
            ),
            const Icon(Icons.calendar_month, color: AppColors.textGreyColor),
          ],
        ),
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
