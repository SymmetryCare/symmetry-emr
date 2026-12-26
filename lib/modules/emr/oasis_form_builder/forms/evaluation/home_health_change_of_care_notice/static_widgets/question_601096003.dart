import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/picker_field.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';

class Question601096003 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question601096003({
    super.key,
    required this.questionWrapper,
  });

  @override
  Widget build(BuildContext context) {
    final normalStyle = FormBuilderTextStyle.normal10style;
    return Text.rich(
      TextSpan(
        text: 'Your home health care is going to change. ',
        style: FormBuilderTextStyle.bold10Style,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: MediaQuery.withNoTextScaling(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Starting on', style: normalStyle),
                    SizedBox(
                      width: PickerField.dateWidth,
                      child: ListenableBuilder(
                        listenable: questionWrapper,
                        builder: (context, child) => StaticDateFieldElement(
                          onDateChange: (date) =>
                              questionWrapper.updateTextFieldValue(
                            0,
                            date.toIso8601String(),
                          ),
                          initialDate: DateTime.tryParse(
                            questionWrapper.question.options!.first.value,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          TextSpan(text: questionWrapper.question.notice, style: normalStyle),
        ],
      ),
      textAlign: TextAlign.start,
    );
  }
}
