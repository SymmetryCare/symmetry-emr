import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_check_box_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/static_decoration.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';

class Question10012005 extends StatelessWidget {
  const Question10012005({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (context, que, ch) {
          var subQuestion = que.subQuestionWrappers;
          if (que.question.id == 10012005) {
            return _buildRnStatus(context, subQuestion);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (que.question.id == 360606001)
                ..._buildVisitNoteRows(subQuestion)
              else ...[
                HorizontalTextFields2(
                    subQuestionWrapper1: subQuestion[0],
                    subQuestionWrapper2: subQuestion[1],
                    option1Index: 0,
                    option2Index: 1),
                // Row(
                //   children: [
                //     Expanded(
                //         child: StaticTextFieldWidget(
                //       subQuestionWrapper: subQuestion[0],
                //       titleFlex: 5,
                //       valueFlex: 4,
                //     )),
                //     Html(
                //       data: 'L:',
                //       shrinkWrap: true,
                //     ),
                //     SizedBox(
                //       width: !Responsive.isTablet(context) ? 100.w : 120.w,
                //       child: StaticTextFieldElement(
                //         option: que.subQuestionWrappers[1].subQuestion.options[0],
                //         subQuestion: subQuestion[1].subQuestion,
                //         onUpdate: (index, value) {
                //           subQuestion[1].updateTextFieldValue(index, value);
                //         },
                //       ),
                //     )
                //   ],
                // ),

                StaticRadioWidget(subQuestionWrapper: subQuestion[2]),
              ],
              const SizedBox(
                height: 20,
              ),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[3]),
              const SizedBox(
                height: 20,
              ),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[4]),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[5]),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[6]),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[7]),
              const SizedBox(
                height: 10,
              ),
              Responsive.isMobile(context)
                  ? Column(
                      children: [
                        StaticCheckBoxWidget(
                            subQuestionWrapper: que.subQuestionWrappers[8]),
                        StaticTextFieldWidget(
                            subQuestionWrapper: que.subQuestionWrappers[9]),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: StaticCheckBoxWidget(
                            subQuestionWrapper: que.subQuestionWrappers[8],
                            columnCount: 4,
                            firstElementWidthMultiplier: 1.5,
                          ),
                        ),
                        Expanded(
                          child: StaticTextFieldWidget(
                              subQuestionWrapper: que.subQuestionWrappers[9]),
                        )
                      ],
                    ),
              const SizedBox(
                height: 10,
              ),
              StaticCheckBoxWidget(
                  subQuestionWrapper: que.subQuestionWrappers[10]),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildVisitNoteRows(List<SubQuestionWrapper> questions) {
    final dominance = questions[2];
    return [
      _labelled(
        _label(questions[0].subQuestion.title),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [_pupilField(questions[0]), _pupilField(questions[1])],
        ),
        labelWidth: 146,
      ),
      _labelled(
        _label(dominance.subQuestion.title),
        Wrap(
          spacing: 16,
          children: [
            for (final option in dominance.subQuestion.options)
              SizedBox(
                width: 126,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StaticRadioElement(
                    subQueWrapper: dominance,
                    optionIndex: option.index,
                    compact: true,
                    tightLabel: true,
                  ),
                ),
              ),
          ],
        ),
        labelWidth: 146,
      ),
    ];
  }

  Widget _buildRnStatus(
    BuildContext context,
    List<SubQuestionWrapper> questions,
  ) {
    final grip = _options(context, questions[3]);
    final dominance = questions[2];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 135).floor().clamp(1, 3);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            _labelled(
              _label(questions[0].subQuestion.title),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _pupilField(questions[0]),
                  _pupilField(questions[1]),
                ],
              ),
              labelWidth: 146,
            ),
            _labelled(
              _label(dominance.subQuestion.title),
              Wrap(
                spacing: 14,
                children: [
                  for (final option in dominance.subQuestion.options)
                    StaticRadioElement(
                      subQueWrapper: dominance,
                      optionIndex: option.index,
                      compact: true,
                      labelBeforeRadio: true,
                    ),
                ],
              ),
              labelWidth: 146,
            ),
            const SizedBox(height: 4),
            _labelled(
              _label(questions[3].subQuestion.title),
              SizedBox(
                width: 298,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final option in grip.take(3))
                          SizedBox(width: 94, child: option),
                      ],
                    ),
                    ...grip.skip(3),
                  ],
                ),
              ),
              labelWidth: 96,
              alignment: WrapCrossAlignment.start,
            ),
            const SizedBox(height: 4),
            ..._options(context, questions[4]),
            Wrap(
              children: [
                for (final option in _options(context, questions[5]))
                  SizedBox(
                      width: constraints.maxWidth / columns, child: option),
              ],
            ),
            ..._options(context, questions[6]),
            ..._options(context, questions[7]),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: _options(context, questions[8]),
            ),
            _labelled(
              _label(questions[9].subQuestion.title),
              SizedBox(width: 220, child: _field(questions[9])),
              labelWidth: 72,
            ),
            ..._options(context, questions[10]),
          ],
        );
      },
    );
  }

  List<Widget> _options(BuildContext context, SubQuestionWrapper wrapper) {
    return StaticCheckBoxWidget(subQuestionWrapper: wrapper)
        .getWidget(context, subQuestionWrapper: wrapper);
  }

  Widget _labelled(
    Widget label,
    Widget control, {
    required double labelWidth,
    WrapCrossAlignment alignment = WrapCrossAlignment.center,
  }) {
    return Wrap(
      runSpacing: 4,
      crossAxisAlignment: alignment,
      children: [SizedBox(width: labelWidth, child: label), control],
    );
  }

  Widget _label(String text) => Html(
        data: text,
        shrinkWrap: true,
        style: FormBuilderTextStyle.htmlTextStyle(false),
      );

  Widget _pupilField(SubQuestionWrapper wrapper) {
    return SizedBox(
      width: 126,
      child: Row(
        spacing: 6,
        children: [
          Text(
            wrapper.subQuestion.options.first.label,
            style: FormBuilderTextStyle.normal10style,
          ),
          Expanded(child: _field(wrapper)),
        ],
      ),
    );
  }

  Widget _field(SubQuestionWrapper wrapper) => StaticTextFieldElement(
        option: wrapper.subQuestion.options.first,
        subQuestion: wrapper.subQuestion,
        onUpdate: wrapper.updateTextFieldValue,
      );
}

class HorizontalTextFields2 extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper1;
  final SubQuestionWrapper subQuestionWrapper2;
  final int option1Index;
  final int option2Index;

  // final double labelWidth;
  // final double textfieldWidth;
  final double? maxWidth;

  // only text widget manage throw expanded

  const HorizontalTextFields2(
      {super.key,
      required this.subQuestionWrapper1,
      required this.option1Index,
      required this.option2Index,
      this.maxWidth,
      required this.subQuestionWrapper2
      // this.labelWidth = 56,
      // this.textfieldWidth = 170
      });

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return SizedBox(
      width: maxWidth,
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                getTitleWidget(context, subQuestionWrapper1.subQuestion),
                Row(
                  children: [
                    Expanded(
                      child: _getTextFieldWidget(subQuestionWrapper1),
                    ),
                    sbw(15),
                    Expanded(
                      child: _getTextFieldWidget(subQuestionWrapper2),
                    ),
                  ],
                )
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Expanded(
                  flex: 5,
                  child:
                      getTitleWidget(context, subQuestionWrapper1.subQuestion),
                ),
                Expanded(
                  flex: 3,
                  child: _getTextFieldWidget(subQuestionWrapper1),
                ),
                sbw(15),

                Expanded(
                  flex: 3,
                  child: _getTextFieldWidget(subQuestionWrapper2),
                ),
                // sbw( Responsive.isTablet(context)?25: 45),
                // _getLabel(subQuestionWrapper, 1),
                // sbw(8),
                //   ChangeNotifierProvider<SubQuestionWrapper>.value(
                //   value: subQuestionWrapper2,
                //   child: Consumer<SubQuestionWrapper>(builder:
                //       (BuildContext context,
                //           SubQuestionWrapper subQuestionWrapper,
                //           Widget? child) {
                //     return _getTextField(subQuestionWrapper, 0);
                //   }),
                // ),
                // _getTextField(subQuestionWrapper, 1),
              ],
            ),
    );
  }

  Widget _getTextFieldWidget(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, SubQuestionWrapper subQuestionWrapper,
            Widget? child) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _getLabel(subQuestionWrapper, 0),
              sbw(8),
              _getTextField(subQuestionWrapper, 0),
            ],
          );
        },
      ),
    );
  }

  Widget _getLabel(SubQuestionWrapper subQuestionWrapper, int optionIndex) {
    final label = subQuestionWrapper.subQuestion.options[optionIndex].label;
    return SizedBox(
      // width: labelWidth,
      child: Text(
        label,
        style: FormBuilderTextStyle.normal10style,
      ),

      // TitleDescription(
      //   title: label,
      // ),
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper, int optionIndex) {
    final option = subQuestionWrapper.subQuestion.options[optionIndex];
    return Expanded(
      // width: textfieldWidth,
      child: StaticTextFieldElement(
        option: option,
        subQuestion: subQuestionWrapper.subQuestion,
        onUpdate: (optionIndex, value) {
          subQuestionWrapper.updateTextFieldValue(optionIndex, value);
        },
      ),
    );
  }

  Widget getTitleWidget(BuildContext context, StaticQuestionModel subQuestion) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        (subQuestion.code != null && subQuestion.code!.isNotEmpty)
            ? Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: InkWell(
                    hoverColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () {
                      PopupHandler.showQuestionCodePopup(
                          context, subQuestion.code!);
                    },
                    child: Text(
                      "(${subQuestion.code})",
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: const Color(0xffFF0000),
                          fontWeight: FontWeight.bold),
                    )),
              )
            : const SizedBox(
                width: 1,
              ),
        Flexible(
          child: Html(
            data: subQuestion.title,
            shrinkWrap: true,
            style: FormBuilderTextStyle.enableDisableHtmlStyle(true),
          ),
        ),
      ],
    );
  }
}
