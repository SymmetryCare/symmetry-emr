import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';

class AnchoredFormDropdown<T> extends StatefulWidget {
  const AnchoredFormDropdown({
    super.key,
    required this.items,
    required this.selected,
    required this.labelFor,
    required this.onChanged,
    required this.hint,
    required this.fieldPadding,
    required this.fieldRadius,
    this.headerStyle,
    this.hintStyle,
    this.downIcon = const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
    this.maxMenuHeight = 225,
    this.itemPadding = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    this.searchable = false,
  });

  final List<T> items;
  final T? selected;
  final String Function(T) labelFor;
  final ValueChanged<T> onChanged;
  final String hint;
  final EdgeInsets fieldPadding;
  final double fieldRadius;
  final TextStyle? headerStyle;
  final TextStyle? hintStyle;
  final Widget downIcon;
  final double maxMenuHeight;
  final EdgeInsets itemPadding;
  final bool searchable;

  @override
  State<AnchoredFormDropdown<T>> createState() =>
      _AnchoredFormDropdownState<T>();
}

class _AnchoredFormDropdownState<T> extends State<AnchoredFormDropdown<T>> {
  final _menu = MenuController();
  final _fieldFocus = FocusNode();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  bool _isOpen = false;

  @override
  void dispose() {
    _fieldFocus.dispose();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggle(BuildContext anchorContext) async {
    if (_menu.isOpen) {
      _menu.close();
      return;
    }
    final box = anchorContext.findRenderObject();
    final media = MediaQuery.of(anchorContext);
    if (box is RenderBox &&
        media.size.height -
                box.localToGlobal(box.size.bottomLeft(Offset.zero)).dy -
                math.max(media.padding.bottom, media.viewInsets.bottom) <
            100) {
      await Scrollable.ensureVisible(anchorContext, alignment: .4);
    }
    if (mounted) {
      _search.clear();
      _menu.open();
    }
  }

  void _syncOpenState() {
    void update() {
      if (mounted && _isOpen != _menu.isOpen) {
        setState(() => _isOpen = _menu.isOpen);
      }
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => update());
    } else {
      update();
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = FormBuilderTextStyle.normal10style;
    final selected = widget.selected;
    return RawMenuAnchor(
      controller: _menu,
      childFocusNode: _fieldFocus,
      consumeOutsideTaps: true,
      onOpen: _syncOpenState,
      onClose: _syncOpenState,
      builder: (context, _, child) => InkWell(
        focusNode: _fieldFocus,
        onTap: () => _toggle(context),
        child: Container(
          padding: widget.fieldPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.textFieldBorderColor),
            borderRadius: BorderRadius.circular(widget.fieldRadius),
          ),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  selected == null ? widget.hint : widget.labelFor(selected),
                  maxLines: selected == null ? 1 : null,
                  overflow: selected == null ? TextOverflow.ellipsis : null,
                  style: selected == null
                      ? widget.hintStyle ?? style
                      : widget.headerStyle ?? style,
                ),
              ),
              _isOpen
                  ? const Icon(Icons.keyboard_arrow_up_rounded, size: 20)
                  : widget.downIcon,
            ],
          ),
        ),
      ),
      overlayBuilder: _buildOptions,
    );
  }

  Widget _buildOptions(BuildContext context, RawMenuOverlayInfo info) {
    final media = MediaQuery.of(context);
    final anchor = info.anchorRect;
    final left = media.padding.left;
    final right = info.overlaySize.width - media.padding.right;
    final bottom = info.overlaySize.height -
        math.max(media.padding.bottom, media.viewInsets.bottom);
    final width = math.min(anchor.width, right - left);
    final height = math.min(widget.maxMenuHeight, bottom - anchor.bottom);
    if (width <= 0 || height <= 0) return const SizedBox.shrink();

    final panel = Positioned(
      left: anchor.left.clamp(left, right - width).toDouble(),
      top: anchor.bottom,
      width: width,
      child: TapRegion(
        groupId: info.tapRegionGroupId,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _menu.close
          },
          child: FocusScope(
            autofocus: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(20),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  // The search box (when shown) stays on top; only the
                  // options scroll under it.
                  constraints: BoxConstraints(
                      maxHeight: height + (widget.searchable ? _searchHeight : 0)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.searchable) _buildSearchField(),
                      Flexible(
                        child: Scrollbar(
                          controller: _scroll,
                          thumbVisibility: true,
                          thickness: 5,
                          radius: const Radius.circular(4),
                          child: SingleChildScrollView(
                            controller: _scroll,
                            child: _buildOptionRows(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Stack(fit: StackFit.expand, children: [panel]);
  }

  Widget _buildOptionRows() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _search,
      builder: (context, query, _) {
        final options = widget.items.where((item) {
          if (widget.searchable && query.text.isNotEmpty) {
            return widget
                .labelFor(item)
                .toLowerCase()
                .contains(query.text.toLowerCase());
          }
          return widget.items.length == 1 || item != widget.selected;
        }).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.searchable && options.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text('No result found.',
                      style: FormBuilderTextStyle.normal10style),
                ),
              ),
            for (final option in options)
              InkWell(
                autofocus: !widget.searchable && option == options.first,
                onTap: () {
                  _menu.close();
                  if (option != widget.selected) widget.onChanged(option);
                },
                child: Padding(
                  padding: widget.itemPadding,
                  child: Text(
                    widget.labelFor(option),
                    style: FormBuilderTextStyle.normal10style,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Room the search box takes above the options.
  static const double _searchHeight = 52;

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: TextField(
        controller: _search,
        autofocus: true,
        style: FormBuilderTextStyle.normal10style,
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFFAFAFA),
          constraints: const BoxConstraints.tightFor(height: 40),
          contentPadding: const EdgeInsets.all(8),
          hintText: 'Search',
          hintStyle: FormBuilderTextStyle.normal10style
              .copyWith(color: AppColors.hintGreyColor),
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _search,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : InkWell(
                    onTap: _search.clear,
                    child: const Icon(Icons.close, size: 18),
                  ),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.withAlpha(64)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.textFieldBorderColor),
          ),
        ),
      ),
    );
  }
}
