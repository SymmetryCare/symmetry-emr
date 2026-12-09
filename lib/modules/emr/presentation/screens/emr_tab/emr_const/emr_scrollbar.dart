import 'package:flutter/material.dart';

/// The scrollbar of the dashboard card dialogs (New Visit Request, Recerts,
/// Patients Waiting For Auth, Late / Today's Documentation, Needs Correction):
/// a thin, always-visible light grey thumb with no track, as the Late
/// Documentation list first had it.
class EmrScrollbar extends StatelessWidget {
  const EmrScrollbar({
    super.key,
    required this.controller,
    required this.child,
    this.scale = 1,
  });

  static const thumbColor = Color(0xFFD5D5D5);

  /// Room a list leaves on its right for the thumb, so rows never sit under it.
  static double gutter(double scale) => 14 * scale;

  final ScrollController controller;
  final Widget child;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return RawScrollbar(
      controller: controller,
      thumbVisibility: true,
      interactive: true,
      thickness: 5 * scale,
      radius: const Radius.circular(6),
      thumbColor: thumbColor,
      child: ScrollConfiguration(
        // The platform scrollbar would draw a second one on web/desktop.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: child,
      ),
    );
  }
}
