import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Width one checkbox / radio option needs, measured with the form's font.
///
/// Fixed column counts or flex shares gave labels ~85 px on the half-width
/// desktop card, so they broke inside words ("Psoriasi-s", "Melano-ma").
class OptionLabelSize {
  OptionLabelSize._();

  // Box or radio (24) + label spacing (4) + flutter_html body margins (8 + 8)
  // + a little slack for HTML vs TextPainter rounding.
  static const double chrome = 24 + 4 + 16 + 6;

  /// A label up to this wide stays on one line; a longer one may wrap, but
  /// only between words.
  static const double oneLineUpTo = 100;

  static double _textWidth(String text, TextScaler scaler) {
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
    return w.ceilToDouble();
  }

  /// The narrowest cell that shows [label] without breaking a word.
  static double minWidth(String label, TextScaler scaler) {
    final text = label
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .trim();
    if (text.isEmpty) return 24;
    final whole = _textWidth(text, scaler);
    if (whole <= oneLineUpTo) return whole + chrome;
    final longestWord = text
        .split(RegExp(r'\s+'))
        .map((w) => _textWidth(w, scaler))
        .reduce(math.max);
    return math.max(longestWord, oneLineUpTo) + chrome;
  }

  /// How many equal columns, at most [max], fit [labels] in [width].
  static int columns(
    BuildContext context,
    Iterable<String> labels,
    double width, {
    int max = 4,
  }) {
    if (labels.isEmpty || !width.isFinite) return max;
    final scaler = MediaQuery.textScalerOf(context);
    final widest = labels.map((l) => minWidth(l, scaler)).reduce(math.max);
    return (width / widest).floor().clamp(1, max).toInt();
  }
}

/// Options in equal columns: [maxColumns], or fewer when a label's words
/// would not fit.
class OptionGrid extends StatelessWidget {
  const OptionGrid({
    super.key,
    required this.labels,
    required this.children,
    this.maxColumns = 4,
    this.runSpacing = 0,
  }) : assert(labels.length == children.length);

  final List<String> labels;
  final List<Widget> children;
  final int maxColumns;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = OptionLabelSize.columns(
          context, labels, constraints.maxWidth,
          max: maxColumns);
      // floor: a rounding hair over the full width would drop the last
      // column to the next line.
      final width = (constraints.maxWidth / columns).floorToDouble();
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: runSpacing,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    });
  }
}

/// A table that keeps at least [minWidth], scrolling sideways in a narrower
/// card instead of squeezing its columns until the words break.
class MinWidthScroll extends StatefulWidget {
  const MinWidthScroll(
      {super.key, required this.minWidth, required this.child});

  final double minWidth;
  final Widget child;

  @override
  State<MinWidthScroll> createState() => _MinWidthScrollState();
}

class _MinWidthScrollState extends State<MinWidthScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= widget.minWidth) return widget.child;
      return Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(width: widget.minWidth, child: widget.child),
          ),
        ),
      );
    });
  }
}
