import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';

/// Shared pagination bar.
///
/// Two layouts:
///  * Compact (default) — centred `‹ 1 … 4 5 6 … 12 ›` controls.
///  * Full bar — when [onItemsPerPageChanged] is given: "Showing 11–20 of 57"
///    on the left, the page controls in the middle and a "Rows per page"
///    limit picker on the right.
///
/// The constructor is backwards compatible with every existing caller.
class PaginationControlsWidget extends StatefulWidget {
  final int currentPage;
  final List<dynamic> items;
  final int itemsPerPage;
  final void Function() onPreviousPagePressed;
  final void Function(int) onPageNumberPressed;
  final void Function() onNextPagePressed;

  /// Show the controls even when every item fits on one page. Off by
  /// default, so screens that rely on the hide-on-one-page behaviour keep it.
  final bool alwaysShow;

  /// Called when the user picks a new page-size limit. Giving it switches on
  /// the full bar (record range + "Rows per page" picker). The caller should
  /// store the new value and go back to page 1.
  final ValueChanged<int>? onItemsPerPageChanged;

  /// Limits offered in the "Rows per page" picker.
  final List<int> pageSizeOptions;

  /// How many records there are in all, when the server pages and [items]
  /// holds only the current page. Null: [items] is the whole list.
  final int? totalItems;

  const PaginationControlsWidget({
    super.key,
    this.alwaysShow = false,
    required this.currentPage,
    required this.items,
    required this.itemsPerPage,
    required this.onPreviousPagePressed,
    required this.onPageNumberPressed,
    required this.onNextPagePressed,
    this.onItemsPerPageChanged,
    this.pageSizeOptions = const [10, 20, 50, 100],
    this.totalItems,
  });

  @override
  State<PaginationControlsWidget> createState() => _PaginationControlsWidgetState();
}

class _PaginationControlsWidgetState extends State<PaginationControlsWidget> {
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _text = Color(0xFF475569);
  static const Color _muted = Color(0xFF94A3B8);
  static const Color _hover = Color(0xFFF1F8FD);

  int get _totalItems => widget.totalItems ?? widget.items.length;
  int get _totalPages => widget.itemsPerPage <= 0 ? 0 : (_totalItems / widget.itemsPerPage).ceil();

  TextStyle _style({Color? color, FontWeight weight = FontWeight.w500, double size = 12}) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color ?? _text, decoration: TextDecoration.none);

  /// Page slots to draw; `null` is an ellipsis. At most 7 slots, so the bar
  /// never grows with the record count: 1 … 4 5 6 … 12.
  List<int?> _pageSlots(int current, int total) {
    if (total <= 7) return [for (var i = 1; i <= total; i++) i];
    if (current <= 4) return [1, 2, 3, 4, 5, null, total];
    if (current >= total - 3) return [1, null, total - 4, total - 3, total - 2, total - 1, total];
    return [1, null, current - 1, current, current + 1, null, total];
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = _totalPages;
    final fullBar = widget.onItemsPerPageChanged != null;
    if (totalPages < 1) return const SizedBox.shrink();
    // The full bar stays visible on one page so the limit can still be changed.
    if (totalPages == 1 && !widget.alwaysShow && !fullBar) return const SizedBox.shrink();

    final controls = _pageControls(totalPages);
    if (!fullBar) return SizedBox(height: 34, child: Center(child: controls));

    return LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 720;
      if (narrow) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 20,
            runSpacing: 8,
            children: [_rangeLabel(), controls, _pageSizePicker()],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 6),
        child: Row(
          children: [
            Expanded(child: Align(alignment: Alignment.centerLeft, child: _rangeLabel())),
            controls,
            Expanded(child: Align(alignment: Alignment.centerRight, child: _pageSizePicker())),
          ],
        ),
      );
    });
  }

  Widget _pageControls(int totalPages) {
    final current = widget.currentPage.clamp(1, totalPages);
    final canGoPrevious = current > 1;
    final canGoNext = current < totalPages;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _arrowButton(Icons.chevron_left_rounded, 'Previous page', canGoPrevious ? widget.onPreviousPagePressed : null),
        const SizedBox(width: 6),
        for (final page in _pageSlots(current, totalPages))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: page == null
                ? SizedBox(width: 24, child: Center(child: Text('…', style: _style(color: _muted, weight: FontWeight.w700))))
                : _pageButton(page, page == current),
          ),
        const SizedBox(width: 6),
        _arrowButton(Icons.chevron_right_rounded, 'Next page', canGoNext ? widget.onNextPagePressed : null),
      ],
    );
  }

  Widget _pageButton(int page, bool selected) {
    return _HoverBox(
      onTap: selected ? null : () => widget.onPageNumberPressed(page),
      builder: (hovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        constraints: const BoxConstraints(minWidth: 30),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ColorManager.blueprime : (hovered ? _hover : Colors.white),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selected ? ColorManager.blueprime : (hovered ? ColorManager.blueprime.withValues(alpha: 0.5) : _border)),
          boxShadow: selected
              ? [BoxShadow(color: ColorManager.blueprime.withValues(alpha: 0.30), blurRadius: 6, offset: const Offset(0, 2))]
              : null,
        ),
        child: Text(
          '$page',
          style: _style(color: selected ? Colors.white : _text, weight: selected ? FontWeight.w700 : FontWeight.w600),
        ),
      ),
    );
  }

  Widget _arrowButton(IconData icon, String tooltip, VoidCallback? onTap) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: _HoverBox(
        onTap: onTap,
        builder: (hovered) => AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: !enabled ? const Color(0xFFF8FAFC) : (hovered ? _hover : Colors.white),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: enabled && hovered ? ColorManager.blueprime.withValues(alpha: 0.5) : _border),
          ),
          child: Icon(icon, size: 20, color: enabled ? _text : const Color(0xFFCBD5E1)),
        ),
      ),
    );
  }

  Widget _rangeLabel() {
    final total = _totalItems;
    final perPage = widget.itemsPerPage;
    final current = widget.currentPage.clamp(1, _totalPages);
    final start = total == 0 ? 0 : (current - 1) * perPage + 1;
    final end = (current * perPage).clamp(0, total);
    return RichText(
      text: TextSpan(
        style: _style(color: _muted),
        children: [
          const TextSpan(text: 'Showing '),
          TextSpan(text: '$start–$end', style: _style(weight: FontWeight.w700)),
          const TextSpan(text: ' of '),
          TextSpan(text: '$total', style: _style(weight: FontWeight.w700)),
          TextSpan(text: total == 1 ? ' record' : ' records'),
        ],
      ),
    );
  }

  Widget _pageSizePicker() {
    final options = {...widget.pageSizeOptions, widget.itemsPerPage}.toList()..sort();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Rows per page', style: _style(color: _muted)),
        const SizedBox(width: 8),
        // Segmented control: every limit visible, one tap to switch.
        Container(
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final n in options) _sizeSegment(n, n == widget.itemsPerPage)],
          ),
        ),
      ],
    );
  }

  Widget _sizeSegment(int n, bool selected) {
    return _HoverBox(
      onTap: selected ? null : () => widget.onItemsPerPageChanged?.call(n),
      builder: (hovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minWidth: 36),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x1A0F172A), blurRadius: 4, offset: Offset(0, 1))]
              : null,
        ),
        child: Text(
          '$n',
          style: _style(
            color: selected ? ColorManager.blueprime : (hovered ? _text : _muted),
            weight: selected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Click target with a hover flag and the right cursor; no ink splash.
class _HoverBox extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget Function(bool hovered) builder;
  const _HoverBox({required this.onTap, required this.builder});

  @override
  State<_HoverBox> createState() => _HoverBoxState();
}

class _HoverBoxState extends State<_HoverBox> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: widget.builder(enabled && _hovered),
      ),
    );
  }
}
