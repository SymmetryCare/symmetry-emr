import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10001008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_datefield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

class Question691121002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question691121002({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    if (questionWrapper.question.id == 681118002) {
      return _buildPatientIncidentDates();
    }
    return Column(
      spacing: 20,
      children: [
        StaticDateTimeFieldElement(
          subQuestionWrapper: questionWrapper.subQuestionWrappers[0],
        ),
        StaticDateFieldWidget(
          subQuestionWrapper: questionWrapper.subQuestionWrappers[1],
        ),
      ],
    );
  }

  Widget _buildPatientIncidentDates() {
    final incident = questionWrapper.subQuestionWrappers[0];
    final reported = questionWrapper.subQuestionWrappers[1];
    final reportedDate = StaticDateFieldWidget(subQuestionWrapper: reported);

    Widget row(Widget label, Widget field, double fieldWidth) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        children: [
          SizedBox(width: 205, child: label),
          SizedBox(width: fieldWidth, child: field),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        row(
          TitleDescription(title: incident.subQuestion.title),
          StaticDateTimeFieldElement(
            subQuestionWrapper: incident,
            separateFields: true,
            separateFieldPadding: 8,
          ),
          324,
        ),
        ListenableBuilder(
          listenable: reported,
          builder: (context, _) => row(
            reportedDate.getTitleWidget(context, reported.subQuestion),
            reportedDate.getOptionsWidgets(context, reported, false).single,
            134,
          ),
        ),
      ],
    );
  }
}
