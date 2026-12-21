import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

/// Musculoskeletal History (OASIS SOC and the other forms that reuse it).
///
/// Column widths come from the measured label widths, so a label never
/// breaks mid-word ("Quadriplegi-a") or drops its colon to a new line.
/// The old layout split the card into fixed flex shares, which on the
/// half-width desktop card left ~85 px per label.
class Question10021001_1 extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;

  const Question10021001_1({super.key, required this.subQuestionWrapper});

  // Checkbox (24) + label spacing (4) + flutter_html body margins (8 + 8)
  // + a little slack for HTML vs TextPainter rounding.
  static const double _itemChrome = 24 + 4 + 16 + 6;
  static const double _gap = 12;
  static const double _rowGap = 6;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          final options = subQuestionWrapper.subQuestion.options;
          final scaler = MediaQuery.textScalerOf(context);
          double widthOf(int i) => itemWidth(options[i].label, scaler);

          return LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _box(subQuestionWrapper, options[0]),
                  _box(subQuestionWrapper, options[1]),
                  _amputation(subQuestionWrapper, options, widthOf, maxWidth),
                  _box(subQuestionWrapper, options[13]),
                  _grid(
                    subQuestionWrapper,
                    [for (var i = 14; i <= 24; i++) options[i]],
                    (o) => itemWidth(o.label, scaler),
                    maxWidth,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// "Amputation:" with its Below Knee / Above Knee / Upper Extremity
  /// (each with R and L) and Other rows. Beside it when there is room,
  /// otherwise indented underneath.
  Widget _amputation(
    SubQuestionWrapper wrapper,
    List<StaticOptionModel> options,
    double Function(int) widthOf,
    double maxWidth,
  ) {
    final ampW = widthOf(2);
    final partW = [3, 6, 9].map(widthOf).reduce(math.max);
    final rW = [4, 7, 10].map(widthOf).reduce(math.max);
    final lW = [5, 8, 11].map(widthOf).reduce(math.max);
    final partsWidth = partW + _gap + rW + _gap + lW;

    Widget part(int label, int r, int l) => Padding(
          padding: const EdgeInsets.only(bottom: _rowGap),
          child: Row(
            children: [
              SizedBox(width: partW, child: _box(wrapper, options[label])),
              const SizedBox(width: _gap),
              SizedBox(width: rW, child: _box(wrapper, options[r])),
              const SizedBox(width: _gap),
              SizedBox(width: lW, child: _box(wrapper, options[l])),
            ],
          ),
        );

    final parts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        part(3, 4, 5),
        part(6, 7, 8),
        part(9, 10, 11),
        // "Other" opens a text popup; let its typed value use the rest
        // of the width.
        _box(wrapper, options[12]),
      ],
    );

    if (ampW + _gap + partsWidth <= maxWidth) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: _rowGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: ampW, child: _box(wrapper, options[2])),
            const SizedBox(width: _gap),
            Expanded(child: parts),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _rowGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _box(wrapper, options[2]),
          const SizedBox(height: _rowGap),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            // Still too narrow for one line: let the row scroll rather
            // than break the labels.
            child: partsWidth + 28 > maxWidth
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: partsWidth, child: parts),
                  )
                : parts,
          ),
        ],
      ),
    );
  }

  /// Equal columns, as many as fit the longest label (1–4).
  Widget _grid(
    SubQuestionWrapper wrapper,
    List<StaticOptionModel> items,
    double Function(StaticOptionModel) widthOf,
    double maxWidth,
  ) {
    final widest = items.map(widthOf).reduce(math.max);
    final cols =
        ((maxWidth + _gap) / (widest + _gap)).floor().clamp(1, 4).toInt();

    final rows = <Widget>[];
    for (var start = 0; start < items.length; start += cols) {
      final cells = <Widget>[];
      for (var c = 0; c < cols; c++) {
        if (c > 0) cells.add(const SizedBox(width: _gap));
        final i = start + c;
        cells.add(Expanded(
          child: i < items.length ? _box(wrapper, items[i]) : const SizedBox(),
        ));
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: _rowGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: cells,
        ),
      ));
    }
    return Column(children: rows);
  }

  /// Width a [SubQuestionCheckbox] needs to show [label] on one line.
  static double itemWidth(String label, TextScaler scaler) {
    final text = label
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .trim();
    if (text.isEmpty) return 24;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontFamily: 'Fira_Sans', fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w.ceilToDouble() + _itemChrome;
  }

  Widget _box(SubQuestionWrapper subQuestionWrapper, StaticOptionModel option) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: option.index,
      isEnabled: true,
    );
  }
}
