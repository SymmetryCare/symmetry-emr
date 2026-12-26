import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_option_widget.dart';

class Question140430002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question140430002({super.key, required this.questionWrapper});

  @override
  Widget build(BuildContext context) {
    return layoutOptions(
      StaticOptionWidget(
        subQuestionWrapper: questionWrapper.subQuestionWrappers.first,
      ),
    );
  }

  static Widget layoutOptions(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 20.w;
        if (Responsive.isMobile(context) || constraints.maxWidth < 720 + gap) {
          return child;
        }
        return Padding(
          padding: EdgeInsetsDirectional.only(
            end: (constraints.maxWidth + gap) / 2,
          ),
          child: child,
        );
      },
    );
  }
}
