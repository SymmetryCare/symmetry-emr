import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

class Question10024002_1 extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final bool roomier;

  const Question10024002_1({
    super.key,
    required this.subQuestionWrapper,
    this.roomier = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ChangeNotifierProvider<SubQuestionWrapper>.value(
          value: subQuestionWrapper,
          child: Consumer<SubQuestionWrapper>(
            builder: (BuildContext context, subQuestionWrapper, Widget? child) {
              final subQuestion = subQuestionWrapper.subQuestion;
              final field = StaticTextFieldElement(
                option: subQuestion.options.first,
                subQuestion: subQuestion,
                onUpdate: subQuestionWrapper.updateTextFieldValue,
              );
              final label = Text(
                subQuestion.options.first.label,
                style: FormBuilderTextStyle.normal10style,
              );
              if (roomier) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final input = SizedBox(width: 146, child: field);
                      if (constraints.maxWidth < 330) {
                        return Column(
                          spacing: 6,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [input, label],
                        );
                      }
                      return Row(
                        spacing: 8,
                        children: [input, Expanded(child: label)],
                      );
                    },
                  ),
                );
              }
              return Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: field,
                  ),
                  SizedBox(
                    width: 15.h,
                  ),
                  Expanded(
                    flex: 7,
                    child: label,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class Question10024002_2 extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;

  const Question10024002_2({super.key, required this.subQuestionWrapper});

  @override
  Widget build(BuildContext context) {
    return StaticRadioWidget(subQuestionWrapper: subQuestionWrapper);
  }
}
