import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_option_widget.dart';

import 'question_140430002.dart';

class Question140430025 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140430025({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return Question140430002.layoutOptions(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20.h,
        children: [
          for (final wrapper in questionWrapper.subQuestionWrappers.take(2))
            StaticOptionWidget(subQuestionWrapper: wrapper),
        ],
      ),
    );
  }
}
