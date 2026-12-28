import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';

class Question10025007 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question10025007({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _buildTable(
        stacked: Responsive.isMobile(context) || constraints.maxWidth < 440,
      ),
    );
  }

  Widget _buildTable({required bool stacked}) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
                flex: 1,
                child: Column(
                  children: [
                    const TitleDescription(
                      title:
                          "<b>1. Is taking</b><br><br> Check if the patient is taking any medications by pharmacological classification, not how it is used, in the following classes",
                    ),
                    if (stacked)
                      const TitleDescription(
                        title:
                            "<b>2. Indication Noted</b><br><br> If Column 1 is checked, check if there is an indication noted for all medications in the drug class",
                      )
                  ],
                )),
            if (!stacked) const Expanded(flex: 1, child: SizedBox()),
          ],
        ),
        Row(
          children: [
            if (!stacked)
              const Expanded(
                flex: 1,
                child: TitleDescription(
                  title:
                      "<b>2. Indication Noted</b><br><br> If Column 1 is checked, check if there is an indication noted for all medications in the drug class",
                ),
              ),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  Text(
                    '↓ Check all that apply ↓',
                    style: FormBuilderTextStyle.normal10style
                        .copyWith(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(
                    height: 25.h,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '1. Is Talking',
                          style: FormBuilderTextStyle.normal10style
                              .copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '2. Indication Noted',
                          style: FormBuilderTextStyle.normal10style
                              .copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
          ],
        ),
        const Divider(),
        ...List.generate(6, (index) {
          final list = [
            "A. <b>Antipsychotic</b>",
            "E. <b>Anticoagulant</b>",
            "F. <b>Antibiotic</b>",
            "H. <b>Opioid</b>",
            "l. <b>Antiplatelet</b>",
            "J. <b>Hypoglycemic</b> (including insulin)",
          ];
          return _getRow(
              list[index],
              questionWrapper.subQuestionWrappers[(index * 2)],
              questionWrapper.subQuestionWrappers[(index * 2) + 1],
              stacked: stacked);
        }),
        _getRow(
          "Z. <b>None of the above</b>",
          questionWrapper.subQuestionWrappers[12],
          null,
          stacked: stacked,
        ),
      ],
    );
  }

  Widget _getRow(
    String title,
    SubQuestionWrapper wrapper1,
    SubQuestionWrapper? wrapper2, {
    required bool stacked,
  }) {
    final label = TitleDescription(title: title);
    final fields = Row(
      spacing: 10,
      children: [
        Expanded(child: StaticRadioWidget(subQuestionWrapper: wrapper1)),
        Expanded(
          child: wrapper2 == null
              ? const SizedBox.shrink()
              : StaticRadioWidget(subQuestionWrapper: wrapper2),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stacked) ...[label, fields] else
          Row(children: [Expanded(child: label), Expanded(child: fields)]),
        if (wrapper2 != null) const Divider(),
      ],
    );
  }
}
