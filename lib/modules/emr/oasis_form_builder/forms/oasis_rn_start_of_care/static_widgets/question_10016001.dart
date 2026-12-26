import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:provider/provider.dart';

class Question10016001 extends StatelessWidget {
  const Question10016001({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (que.question.id == 10016001 ||
            que.question.id == 300536001 ||
            !Responsive.isMobile(context)) {
          return _buildRnHistory(context, que);
        }
        return Column(
          children: [
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[0]),
            Row(
              children: [
                Expanded(
                  child: StaticCheckBoxWidget(
                      subQuestionWrapper: que.subQuestionWrappers[1]),
                ),
                Expanded(
                  child: StaticCheckBoxWidget(
                      subQuestionWrapper: que.subQuestionWrappers[2]),
                ),
                const Expanded(child: const SizedBox.shrink()),
              ],
            ),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[3]),
          ],
        );
      }),
    );
  }

  Widget _buildRnHistory(BuildContext context, QuestionWrapper question) {
    final groups = question.subQuestionWrappers;
    final left = StaticCheckBoxWidget(subQuestionWrapper: groups[1])
        .getWidget(context, subQuestionWrapper: groups[1]);
    final right = StaticCheckBoxWidget(subQuestionWrapper: groups[2])
        .getWidget(context, subQuestionWrapper: groups[2]);
    final rowCount = left.length > right.length ? left.length : right.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StaticCheckBoxWidget(subQuestionWrapper: groups[0]),
        LayoutBuilder(builder: (context, constraints) {
          if (question.question.id == 300536001 &&
              constraints.maxWidth < 310) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [...left, ...right],
            );
          }
          return ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                for (var index = 0; index < rowCount; index++)
                  TableRow(children: [
                    index < left.length ? left[index] : const SizedBox.shrink(),
                    index < right.length ? right[index] : const SizedBox.shrink(),
                  ]),
              ],
            ),
          );
        }),
        StaticCheckBoxWidget(subQuestionWrapper: groups[3]),
      ],
    );
  }
}
