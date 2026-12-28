import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// Shows [card] next to [child]: on hover with a mouse, on tap with a finger
/// or a pen (tablets and phones have no hover).
///
/// A tapped card stays open until [child] is tapped again or anything outside
/// the two is touched. That outside touch still does its own job, so tapping
/// another button closes the card and presses the button. A mouse click is
/// not handled here: it goes to whatever [child] sits on, as before.
class HoverTapCard extends StatefulWidget {
  const HoverTapCard({
    super.key,
    required this.card,
    required this.child,
    required this.width,
    this.offset = Offset.zero,
    this.cursor = MouseCursor.defer,
    this.semanticLabel,
  });

  final WidgetBuilder card;
  final Widget child;

  /// The card's width; less when the screen is narrower.
  final double width;

  /// Where the card's top left corner goes, from [child]'s top left corner.
  /// The card is moved back in when it would leave the screen.
  final Offset offset;

  final MouseCursor cursor;

  /// What a screen reader says for the tap, e.g. "Show patient details".
  final String? semanticLabel;

  @override
  State<HoverTapCard> createState() => _HoverTapCardState();
}

class _HoverTapCardState extends State<HoverTapCard> {
  static const _touchDevices = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  final OverlayPortalController _portal = OverlayPortalController();
  bool _hovered = false;
  bool _tapped = false;

  void _update({bool? hovered, bool? tapped}) {
    setState(() {
      _hovered = hovered ?? _hovered;
      _tapped = tapped ?? _tapped;
    });
    final open = _hovered || _tapped;
    if (open == _portal.isShowing) return;
    open ? _portal.show() : _portal.hide();
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: this,
      onTapOutside: _tapped ? (_) => _update(tapped: false) : null,
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: _buildCard,
        child: MouseRegion(
          cursor: widget.cursor,
          onEnter: (_) => _update(hovered: true),
          onExit: (_) => _update(hovered: false),
          child: Semantics(
            button: true,
            label: widget.semanticLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              supportedDevices: _touchDevices,
              onTap: () => _update(tapped: !_tapped),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, OverlayChildLayoutInfo info) {
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _CardLayout(
          anchor: MatrixUtils.transformPoint(
              info.childPaintTransform, widget.offset),
          width: widget.width,
        ),
        // A hover card never takes the pointer, so it can't end its own hover
        // when it is moved over the child.
        child: IgnorePointer(
          ignoring: !_tapped,
          child: TapRegion(
            groupId: this,
            child: SingleChildScrollView(
              clipBehavior: Clip.none,
              child: widget.card(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// Puts the card at [anchor], moved as needed to stay [_margin] inside the
/// screen.
class _CardLayout extends SingleChildLayoutDelegate {
  const _CardLayout({required this.anchor, required this.width});

  final Offset anchor;
  final double width;

  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = constraints.deflate(const EdgeInsets.all(_margin)).biggest;
    return BoxConstraints(
      minWidth: math.min(width, room.width),
      maxWidth: math.min(width, room.width),
      maxHeight: room.height,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double inside(double at, double child, double screen) =>
        at.clamp(_margin, math.max(_margin, screen - child - _margin)).toDouble();
    return Offset(
      inside(anchor.dx, childSize.width, size.width),
      inside(anchor.dy, childSize.height, size.height),
    );
  }

  @override
  bool shouldRelayout(_CardLayout old) =>
      old.anchor != anchor || old.width != width;
}
