import 'package:flutter/material.dart';

/// A column sort in a dashboard card dialog table: which column (its
/// index in the header row) and which way. No sort = null.
///
/// A click on a sortable heading cycles ascending → descending → off, as the
/// Billing tables do.
@immutable
class EmrColumnSort {
  const EmrColumnSort(this.column, {this.ascending = true});

  final int column;
  final bool ascending;

  /// The sort after a click on [column]'s heading.
  static EmrColumnSort? next(EmrColumnSort? current, int column) {
    if (current == null || current.column != column) {
      return EmrColumnSort(column);
    }
    if (current.ascending) return EmrColumnSort(column, ascending: false);
    return null;
  }

  /// [ascending] when this sort is on [column], else null.
  bool? on(int column) => this.column == column ? ascending : null;

  /// [rows] in [keyOf]'s order (a stable sort: equal keys keep their
  /// order). Keys may be dates, numbers or text; text compares without case.
  /// Rows without a key (null or blank text) always go last, whichever way.
  List<T> apply<T>(List<T> rows, Comparable<Object?>? Function(T row) keyOf) {
    Comparable<Object?>? key(T row) {
      final value = keyOf(row);
      if (value is String) {
        final text = value.trim().toLowerCase();
        return text.isEmpty || text == '-' || text == '—' ? null : text;
      }
      return value;
    }

    final indexed = [
      for (var i = 0; i < rows.length; i++) (i, rows[i], key(rows[i])),
    ];
    indexed.sort((a, b) {
      final x = a.$3, y = b.$3;
      if (x == null || y == null) {
        if (x == null && y == null) return a.$1.compareTo(b.$1);
        return x == null ? 1 : -1;
      }
      final byKey = ascending ? x.compareTo(y) : y.compareTo(x);
      return byKey != 0 ? byKey : a.$1.compareTo(b.$1);
    });
    return [for (final entry in indexed) entry.$2];
  }

  @override
  bool operator ==(Object other) =>
      other is EmrColumnSort &&
      other.column == column &&
      other.ascending == ascending;

  @override
  int get hashCode => Object.hash(column, ascending);
}

/// A clickable sortable heading. No arrows while the table isn't sorted by it;
/// while it is, a vertical pair ▲ over ▼ shows beside the blue heading, and
/// only the active one is blue: ▲ ascending, ▼ descending. [ascendingHint]
/// and [descendingHint] word the tooltip ("oldest first" for dates).
class EmrSortableHeading extends StatelessWidget {
  const EmrSortableHeading({
    super.key,
    required this.label,
    required this.style,
    required this.ascending,
    required this.onTap,
    this.iconSize = 13,
    this.ascendingHint = 'oldest first',
    this.descendingHint = 'newest first',
  });

  /// Tooltip words for a text column.
  static const textHints = ('A to Z', 'Z to A');

  /// Tooltip words for a number / percentage column.
  static const numberHints = ('lowest first', 'highest first');

  final String ascendingHint;
  final String descendingHint;

  final String label;
  final TextStyle style;

  /// null = the table isn't sorted by this column.
  final bool? ascending;
  final VoidCallback onTap;
  final double iconSize;

  static const activeColor = Color(0xFF0089B3);
  static const idleColor = Color(0xFFC4C4C4);

  @override
  Widget build(BuildContext context) {
    final ascending = this.ascending;
    // The caret glyphs sit mid-box (▲ at 9–14/24, ▼ at 10–15/24), so each
    // is offset to meet just above / below the pair's centre line.
    final glyph = iconSize * 1.9;
    final height = glyph * .55;
    final gap = glyph * .035;
    Widget caret(IconData icon, bool on, double top) => Positioned(
          left: -glyph * .25,
          top: top,
          child: Icon(icon,
              size: glyph, color: on ? activeColor : idleColor),
        );
    return Tooltip(
      message: ascending == null
          ? 'Sort $ascendingHint'
          : ascending
              ? 'Sort $descendingHint'
              : 'Clear sort',
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: ascending == null
                      ? style
                      : style.copyWith(color: activeColor),
                ),
              ),
              if (ascending != null) ...[
                SizedBox(width: iconSize * .2),
                SizedBox(
                  width: glyph * .5,
                  height: height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      caret(Icons.arrow_drop_up, ascending,
                          height / 2 - gap - glyph * 14 / 24),
                      caret(Icons.arrow_drop_down, !ascending,
                          height / 2 + gap - glyph * 10 / 24),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
