import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/option_data_model.dart';

class DynamicCheckBoxSection extends StatelessWidget {
  const DynamicCheckBoxSection({super.key, required this.questionWrapper});

  final QuestionWrapper questionWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: Consumer<QuestionWrapper>(
        builder: (BuildContext context, questionWrapper, Widget? child) {
          final question = questionWrapper.question;
          final isRnSelfMonitoring = question.id == 10008002;
          final isSpeechSelfMonitoring = question.id == 390649002;
          final painColumnWeights = switch (question.id) {
            390648004 => const [21, 20, 25, 17, 17],
            390648008 => const [24, 22, 29, 25],
            390648009 => const [28, 19, 19, 34],
            390648010 => const [43, 57],
            _ => null,
          };
          final options = question.options;
          final optionsAlignment =
              question.optionsAlignment ?? OptionsAlignment.vertical;
          //if desktop not check box show vertical
          return (optionsAlignment == OptionsAlignment.vertical)
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ...options!.map((option) {
                    return _getCheckBox(
                        questionWrapper, option, optionsAlignment);
                  }),
                ])
              : LayoutBuilder(builder: (context, constraints) {
                  // Up to 4 columns, but never narrower than ~150 px so
                  // labels like "Cramping" stay on one line in half-width cards.
                  final maxColumns = isSpeechSelfMonitoring
                      ? 5
                      : isRnSelfMonitoring
                      ? (constraints.maxWidth >= 450 ? 5 : 3)
                      : (Responsive.isMobile(context) ? 2 : 4);
                  final minColumnWidth = isSpeechSelfMonitoring
                      ? 73
                      : (isRnSelfMonitoring ? 90 : 150);
                  final columnWeights =
                      constraints.maxWidth >= (question.id == 390648004 ? 610 : 390)
                          ? painColumnWeights
                          : null;
                  final columnCount =
                      (constraints.maxWidth / minColumnWidth)
                          .floor()
                          .clamp(1, maxColumns);
                  final widths = columnWeights?.map((weight) {
                    return (constraints.maxWidth * weight / 100).floorToDouble();
                  }).toList();
                  final itemWidth = constraints.maxWidth / columnCount;
                  return Wrap(
                    crossAxisAlignment: WrapCrossAlignment.start,
                    children: [
                      for (final (position, option) in options!.indexed)
                        SizedBox(
                          width: widths == null
                              ? (isSpeechSelfMonitoring
                                  ? itemWidth.floorToDouble()
                                  : itemWidth)
                              : widths[position % widths.length],
                          child: _getCheckBox(
                              questionWrapper, option, optionsAlignment),
                        ),
                    ],
                  );
                });
        },
      ),
    );
  }

  Widget _getCheckBox(QuestionWrapper questionWrapper, OptionDataModel option,
      OptionsAlignment optionsAlignment) {
    final isTransferPayment = questionWrapper.question.id == 50141006;
    return DynamicCheckboxElement(
      label: option.label,
      value: option.value,
      selected: option.selected,
      onTap: (bool value, index) {
        questionWrapper.toggleOption(index);
      },
      index: option.index,
      padding: switch (questionWrapper.question.id) {
        10008002 || 370621002 || 380637002 => const EdgeInsets.only(left: 5),
        50141006 => const EdgeInsets.symmetric(vertical: 4),
        390646001 || 390647002 || 390648001 || 390648004 =>
          const EdgeInsets.fromLTRB(6, 2, 0, 2),
        390648008 || 390648009 || 390648010 =>
          const EdgeInsets.symmetric(vertical: 2),
        _ => null,
      },
      labelSpacing: switch (questionWrapper.question.id) {
        390646001 => 29,
        390648001 => 9,
        370621002 || 380637002 || 390648004 || 390648008 || 390648009 || 390649002 => 0,
        _ => isTransferPayment ? 18 : 4,
      },
      optionsAlignment: optionsAlignment,
      hint: option.hint,
      popupCode: option.popupCode,
      onPopupValueChange: (popupValue) {
        questionWrapper.addNotesToOption(option.index, popupValue);
      },
    );
  }
}

/*GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4, mainAxisExtent: 33),
                  itemBuilder: (ctx, index) {
                    final option = questionWrapper.question.options![index];
                    return Row(
                      children: [
                        Expanded(
                          child: DynamicCheckboxElement(
                            label: option.label,
                            value: option.value,
                            selected: option.selected,
                            onTap: (bool value, index) {
                              questionWrapper.toggleOption(index);
                            },
                            index: option.index,
                            optionsAlignment: optionsAlignment,
                            hint: option.hint,
                            popupCode: option.popupCode,
                            onPopupValueChange: (popupValue) {
                              questionWrapper.updateTextFieldValue(
                                  option.index, popupValue);
                            },
                          ),
                        ),
                      ],
                    );
                  },
                  itemCount: questionWrapper.question.options!.length,
                )*/
