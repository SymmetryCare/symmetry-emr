import 'package:flutter/material.dart';

/// A date column sort in a dashboard card dialog table: which column (its
/// index in the header row) and which way. No sort = null.
///
/// A click on a date heading cycles ascending → descending → off, as the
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

  /// [rows] in date order (a stable sort: equal dates keep their order).
  /// Rows without a date always go last, whichever way.
  List<T> apply<T>(List<T> rows, DateTime? Function(T row) dateOf) {
    final indexed = [
      for (var i = 0; i < rows.length; i++) (i, rows[i], dateOf(rows[i])),
    ];
    indexed.sort((a, b) {
      final x = a.$3, y = b.$3;
      if (x == null || y == null) {
        if (x == null && y == null) return a.$1.compareTo(b.$1);
        return x == null ? 1 : -1;
      }
      final byDate = ascending ? x.compareTo(y) : y.compareTo(x);
      return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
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

/// A clickable date heading: a faint ⇅ while the table isn't sorted by it,
/// a blue ↑ (oldest first) or ↓ (newest first) while it is.
class EmrSortableHeading extends StatefulWidget {
  const EmrSortableHeading({
    super.key,
    required this.label,
    required this.style,
    required this.ascending,
    required this.onTap,
    this.iconSize = 13,
  });

  final String label;
  final TextStyle style;

  /// null = the table isn't sorted by this column.
  final bool? ascending;
  final VoidCallback onTap;
  final double iconSize;

  static const activeColor = Color(0xFF0089B3);
  static const idleColor = Color(0xFFB0B0B0);

  @override
  State<EmrSortableHeading> createState() => _EmrSortableHeadingState();
}

class _EmrSortableHeadingState extends State<EmrSortableHeading> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ascending = widget.ascending;
    final active = ascending != null;
    return Tooltip(
      message: ascending == null
          ? 'Sort oldest first'
          : ascending
              ? 'Sort newest first'
              : 'Clear sort',
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: active
                      ? widget.style
                          .copyWith(color: EmrSortableHeading.activeColor)
                      : widget.style,
                ),
              ),
              SizedBox(width: widget.iconSize * .2),
              Icon(
                ascending == null
                    ? Icons.unfold_more
                    : ascending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                size: widget.iconSize,
                color: active || _hovered
                    ? EmrSortableHeading.activeColor
                    : EmrSortableHeading.idleColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
