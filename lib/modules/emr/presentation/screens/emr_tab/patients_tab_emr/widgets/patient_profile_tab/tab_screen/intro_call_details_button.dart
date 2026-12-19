import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// Patient Profile → Initial Contact: "Intro Call Details" (was "Edit Intro
/// Call Details"). Shown only once the intro call is complete (RIS Initial
/// Contact → "Intro Call Complete"); before that there is nothing to show.
class IntroCallDetailsButton extends StatelessWidget {
  final bool introCallComplete;
  final VoidCallback onPressed;

  const IntroCallDetailsButton({
    super.key,
    required this.introCallComplete,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!introCallComplete) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: ElevatedButton(
        key: const ValueKey('intro-call-details'),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.blueprime,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        child: Text(
          'Intro Call Details',
          style: TextStyle(
            fontSize: FontSize.s14,
            fontWeight: FontWeight.w700,
            color: ColorManager.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
