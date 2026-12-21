// Small pieces shared by the Add Discipline popup, the episode calendar and
// its Add / Edit visit popup (ProHealth design: blue pills, rounded fields).

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';

import 'new_discipline_data.dart';

const kNdFieldBorder = Color(0xFFD2D2D2);
const kNdText = Color(0xFF575757);

TextStyle ndLabel() => TextStyle(
    fontSize: FontSize.s12,
    fontWeight: FontWeight.w600,
    color: ColorManager.mediumgrey,
    decoration: TextDecoration.none);

TextStyle ndValue([Color color = kNdText]) => TextStyle(
    fontSize: FontSize.s12, color: color, decoration: TextDecoration.none);

/// White pill with a blue outline ("Add Discipline", "Cancel Visit").
/// Greyed and inert when [onPressed] is null.
class NdOutlinePill extends StatelessWidget {
  const NdOutlinePill({
    super.key,
    required this.text,
    required this.onPressed,
    this.width = 100,
    this.color,
  });

  final String text;
  final VoidCallback? onPressed;
  final double width;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = onPressed == null
        ? ColorManager.faintGrey
        : (color ?? ColorManager.blueprime);
    return SizedBox(
      width: width,
      height: 32,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          side: BorderSide(color: c),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          foregroundColor: c,
          backgroundColor: Colors.white,
        ),
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: c)),
      ),
    );
  }
}

/// Solid blue pill ("Submit", "Save"); pale blue while [enabled] is false.
class NdSolidPill extends StatelessWidget {
  const NdSolidPill({
    super.key,
    required this.text,
    required this.onPressed,
    this.enabled = true,
    this.width = 100,
  });

  final String text;
  final VoidCallback onPressed;
  final bool enabled;
  final double width;

  @override
  Widget build(BuildContext context) => CustomElevatedButton(
        text: text,
        width: width,
        height: 32,
        borderRadius: 20,
        paddingVertical: 0,
        isSelectShow: enabled,
        disabledColor: ColorManager.blueprime.withAlpha(90),
        style: const TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: Colors.white),
        onPressed: onPressed,
      );
}

/// Rounded dropdown box with a hint, as in the design.
class NdDropdown extends StatelessWidget {
  const NdDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.hint,
    required this.onChanged,
    this.labelOf,
    this.error = false,
  });

  final String? value;
  final List<String> items;
  final String hint;
  final ValueChanged<String?>? onChanged;
  final String Function(String)? labelOf;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 12, right: 8),
      decoration: BoxDecoration(
        // Grey like the other read-only fields when it can't be changed.
        color: onChanged == null ? const Color(0xFFF6F6F6) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: error ? ColorManager.red : kNdFieldBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : null,
          isExpanded: true,
          hint: Text(hint, style: ndValue(ColorManager.faintGrey)),
          disabledHint: Text(hint, style: ndValue(ColorManager.faintGrey)),
          icon: const Icon(Icons.arrow_drop_down, color: kNdText),
          style: ndValue(),
          borderRadius: BorderRadius.circular(6),
          dropdownColor: Colors.white,
          items: [
            for (final i in items)
              DropdownMenuItem(
                value: i,
                child: Text(labelOf?.call(i) ?? i,
                    overflow: TextOverflow.ellipsis, style: ndValue()),
              ),
          ],
          onChanged: items.isEmpty ? null : onChanged,
        ),
      ),
    );
  }
}

/// Round avatar with the discipline's badge in the corner: the clinician's
/// photo, else the initials of [name], else a person-add icon (no clinician
/// yet).
class NdDisciplineAvatar extends StatelessWidget {
  const NdDisciplineAvatar(
      {super.key, required this.code, this.name = '', this.imgUrl = ''});

  final String code;
  final String name;
  final String imgUrl;

  @override
  Widget build(BuildContext context) {
    final color = disciplineColor(code);
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withAlpha(36),
              border: Border.all(color: color.withAlpha(90)),
            ),
            child: _photoOr(initials.isEmpty
                ? Icon(Icons.person_add_alt_1, size: 18, color: color)
                : Text(initials,
                    style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: color))),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: Colors.white),
              ),
              child: Text(code,
                  style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  /// The photo when there is one (falls back to [fallback] if it fails).
  Widget _photoOr(Widget fallback) {
    final url = imgUrl.trim();
    if (!url.startsWith('http')) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

/// A care-team row while it loads.
class NdRowSkeleton extends StatelessWidget {
  const NdRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        child: EmrShimmer(
          child: Row(
            children: [
              EmrShimmerBox(width: 36, height: 36, circle: true),
              SizedBox(width: 12),
              EmrShimmerBox(width: 130),
              Spacer(),
              EmrShimmerBox(width: 60),
            ],
          ),
        ),
      );
}
