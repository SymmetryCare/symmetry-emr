import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class Question10018011 extends StatelessWidget {
  const Question10018011({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  static const _labels = [
    '',
    'Able to draw up insulin ',
    'If no, who assist patient:',
    'Able to administer insulin',
    'If no, who assist patient?',
    '',
    'Blood Sugar Glucometer Used:',
    'If yes, how often checked:',
    'Diabetic foot inspection/findings',
  ];

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        if (que.question.id == 10018011) {
          return _buildRnHistory(context, que);
        }
        return Column(
          children: [
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[0]),
            ...List.generate(
              9,
              (index) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 5.h),
                  child: Responsive.isMobile(context)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            index == 5 || index == 0
                                ? StaticCheckBoxWidget(
                                    subQuestionWrapper: que.subQuestionWrappers[
                                        index == 0 ? 1 : 7])
                                : Html(
                                    data: _labels[index],
                                    shrinkWrap: true,
                                    style: FormBuilderTextStyle.htmlTextStyle(
                                        false),
                                  ),
                            index == 5
                                ? Container()
                                : [0, 1, 3, 6].contains(index)
                                    ? StaticRadioWidget(
                                        subQuestionWrapper:
                                            que.subQuestionWrappers[[
                                          2,
                                          3,
                                          0,
                                          5,
                                          0,
                                          0,
                                          8
                                        ].elementAt(index)],
                                      )
                                    : StaticTextFieldWidget(
                                        subQuestionWrapper:
                                            que.subQuestionWrappers[[
                                          0,
                                          0,
                                          4,
                                          0,
                                          6,
                                          0,
                                          0,
                                          9,
                                          10
                                        ].elementAt(index)],
                                      )
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              flex: index == 5 ? 3 : 2,
                              child: index == 5 || index == 0
                                  ? StaticCheckBoxWidget(
                                      subQuestionWrapper:
                                          que.subQuestionWrappers[
                                              index == 0 ? 1 : 7])
                                  : Html(
                                      data: _labels[index],
                                      shrinkWrap: true,
                                      style: FormBuilderTextStyle.htmlTextStyle(
                                          false),
                                    ),
                            ),
                            index == 5
                                ? const Spacer(
                                    flex: 3,
                                  )
                                : Expanded(
                                    flex: 3,
                                    child: [0, 1, 3, 6].contains(index)
                                        ? StaticRadioWidget(
                                            subQuestionWrapper:
                                                que.subQuestionWrappers[[
                                              2,
                                              3,
                                              0,
                                              5,
                                              0,
                                              0,
                                              8
                                            ].elementAt(index)],
                                          )
                                        : Row(
                                            children: [
                                              Expanded(
                                                child: Container(
                                                  child: StaticTextFieldWidget(
                                                    subQuestionWrapper: que
                                                        .subQuestionWrappers[[
                                                      0,
                                                      0,
                                                      4,
                                                      0,
                                                      6,
                                                      0,
                                                      0,
                                                      9,
                                                      10
                                                    ].elementAt(index)],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                          ],
                        ),
                );
              },
            ),
            StaticCheckBoxWidget(
                subQuestionWrapper: que.subQuestionWrappers[11]),
          ],
        );
      }),
    );
  }

  Widget _buildRnHistory(BuildContext context, QuestionWrapper question) {
    final groups = question.subQuestionWrappers;
    Widget checkbox(int index) =>
        StaticCheckBoxWidget(subQuestionWrapper: groups[index]);
    Widget label(int index) => Html(
          data: _labels[index],
          shrinkWrap: true,
          style: FormBuilderTextStyle.htmlTextStyle(false),
        );
    Widget radios(int index) => Wrap(
          spacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: StaticRadioWidget(
            subQuestionWrapper: groups[index],
            compact: true,
          ).getWidget(context, groups[index]),
        );
    Widget field(int index) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 310),
          child: StaticTextFieldWidget(subQuestionWrapper: groups[index]),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        Widget row(Widget title, Widget control) {
          if (constraints.maxWidth < 535) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                Padding(
                    padding: const EdgeInsets.only(left: 8), child: control),
              ],
            );
          }
          return Row(
            children: [
              SizedBox(width: 166, child: title),
              Expanded(
                  child:
                      Align(alignment: Alignment.centerLeft, child: control)),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            checkbox(0),
            row(checkbox(1), radios(2)),
            row(label(1), radios(3)),
            row(label(2), field(4)),
            row(label(3), radios(5)),
            row(label(4), field(6)),
            checkbox(7),
            row(label(6), radios(8)),
            row(label(7), field(9)),
            row(label(8), field(10)),
            checkbox(11),
          ],
        );
      },
    );
  }
}
