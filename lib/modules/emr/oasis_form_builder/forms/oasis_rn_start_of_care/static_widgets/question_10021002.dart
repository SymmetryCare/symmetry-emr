import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10021001.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

/// MD - Ordered Restrictions (Musculoskeletal): "No Weightbearing
/// Restrictions", then WBAT / TTWB / PWB / NWB, each with its limb boxes
/// (LLE, RLE, LUE, RUE).
///
/// The layout follows the card's own width, not the screen's: when the
/// limb boxes fit beside the widest label they sit in one aligned column;
/// otherwise (narrow card, e.g. the Comments panel is open) they go under
/// their label and wrap. The old fixed 40/60 split ran LUE/RUE off the card
/// and broke labels mid-word ("No Weigh tbearing").
class Question10021002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question10021002({super.key, required this.questionWrapper});

  static const double _gap = 12;
  static const double _indent = 28; // under the label, past its checkbox

  @override
  Widget build(BuildContext context) {
    final wrappers = questionWrapper.subQuestionWrappers;
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(StaticOptionModel o) =>
        Question10021001_1.itemWidth(o.label, scaler);

    final rows = wrappers.skip(1).toList();
    // Widest label, and widest set of limb boxes, over all rows.
    var labelWidth = 0.0;
    var limbsWidth = 0.0;
    for (final w in rows) {
      final options = w.subQuestion.options;
      if (options.isEmpty) continue;
      labelWidth = math.max(labelWidth, widthOf(options[0]));
      final limbs = options.skip(1).map(widthOf);
      limbsWidth = math.max(
        limbsWidth,
        limbs.fold(0.0, (a, b) => a + b) +
            _gap * math.max(0, limbs.length - 1),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final inline = labelWidth + _gap + limbsWidth <= constraints.maxWidth;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChangeNotifierProvider<SubQuestionWrapper>.value(
            value: wrappers[0],
            child: Consumer<SubQuestionWrapper>(
              builder: (context, subQuestionWrapper, _) =>
                  _checkBox(subQuestionWrapper,
                      subQuestionWrapper.subQuestion.options[0], true),
            ),
          ),
          for (final w in rows)
            _row(w, inline: inline, labelWidth: labelWidth, widthOf: widthOf),
        ],
      );
    });
  }

  Widget _row(
    SubQuestionWrapper subQuestionWrapper, {
    required bool inline,
    required double labelWidth,
    required double Function(StaticOptionModel) widthOf,
  }) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          final options = subQuestionWrapper.subQuestion.options;
          final label = _checkBox(subQuestionWrapper, options[0], true);
          // Each limb box gets its measured width: bounded, one line.
          final limbs = [
            for (final option in options.skip(1))
              SizedBox(
                width: widthOf(option),
                child: _checkBox(
                    subQuestionWrapper, option, options[0].selected),
              ),
          ];
          if (inline) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(width: labelWidth, child: label),
                const SizedBox(width: _gap),
                ...[
                  for (var i = 0; i < limbs.length; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    limbs[i],
                  ],
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              if (limbs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: _indent),
                  child: Wrap(spacing: _gap, children: limbs),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _checkBox(SubQuestionWrapper subQuestionWrapper,
      StaticOptionModel option, bool enabled) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: option.index,
      isEnabled: enabled,
    );
  }
}
