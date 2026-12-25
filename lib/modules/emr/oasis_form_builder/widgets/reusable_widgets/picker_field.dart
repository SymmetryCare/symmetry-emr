import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

/// A picked date or time (or its hint) on one line. In a narrow field the
/// text gets smaller instead of being cut to "MM-DD-...".
class PickerText extends StatelessWidget {
  const PickerText({
    super.key,
    required this.value,
    required this.hint,
    this.style,
    this.hintStyle,
  });

  final String? value;
  final String hint;
  final TextStyle? style;
  final TextStyle? hintStyle;

  @override
  Widget build(BuildContext context) {
    final textStyle = style ?? FormBuilderTextStyle.normal10style;
    return Semantics(
      textField: true,
      readOnly: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value ?? hint,
          maxLines: 1,
          softWrap: false,
          style: value != null
              ? textStyle
              : hintStyle ??
                  textStyle.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.hintGreyColor,
                  ),
        ),
      ),
    );
  }
}

/// The bordered date / time box of the forms: value, then the icon.
///
/// Fixed logical px: ScreenUtil runs on a 360-wide design, so the old `5.w`
/// padding was 20+ px a side on desktop and left no room for the date.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.value,
    required this.onTap,
    this.hint = dateHint,
    this.icon = Icons.calendar_month,
    this.enabled = true,
    this.bordered = true,
  });

  static const dateHint = 'MM-DD-YYYY';
  static const timeHint = 'HH:MM:SS AM/PM';

  /// Room for the whole date / time at the normal text size.
  static const double dateWidth = 136;
  static const double timeWidth = 168;

  /// Below this the icon goes, so the date stays readable. The whole box
  /// opens the picker, so nothing is lost.
  static const double _iconFrom = 104;

  final String? value;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;
  final bool enabled;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(5.r),
      child: Container(
        constraints:
            BoxConstraints(minHeight: Responsive.isDesktop(context) ? 38 : 48),
        decoration: bordered
            ? BoxDecoration(
                border: Border.all(color: AppColors.textFieldBorderColor),
                borderRadius: BorderRadius.circular(5.r),
                color: Colors.white,
              )
            : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showIcon = constraints.maxWidth >= _iconFrom;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: showIcon ? 8 : 5),
              child: Row(
                children: [
                  Expanded(
                    child: PickerText(
                      value: value,
                      hint: hint,
                      style: enabled
                          ? null
                          : FormBuilderTextStyle.normal10style
                              .copyWith(color: AppColors.greyColor),
                    ),
                  ),
                  if (showIcon) ...[
                    const SizedBox(width: 4),
                    Icon(icon, size: 20, color: AppColors.textGreyColor),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A field and the hint after it, sharing the row half and half.
///
/// Many questions have a blank hint, which only makes the field half as wide.
/// In a narrow card, such as with the comments open, that left ~88 px, so the
/// field never goes under [minFieldWidth] while there is room for it.
class FieldWithHint extends StatelessWidget {
  const FieldWithHint({
    super.key,
    required this.field,
    required this.hintText,
    required this.hint,
    this.inlineHint = false,
    this.minFieldWidth = PickerField.dateWidth,
  });

  final Widget field;
  final String? hintText;
  final Widget hint;
  final bool inlineHint;
  final double minFieldWidth;

  /// What a real hint ("inches") keeps at least.
  static const double _minHintWidth = 56;

  @override
  Widget build(BuildContext context) {
    if (hintText == null || hintText!.isEmpty) return field;
    final blank = hintText!.trim().isEmpty;
    if (inlineHint) {
      return Row(children: [Expanded(child: field), if (!blank) hint]);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final available = blank ? width : math.max(0.0, width - _minHintWidth);
        final fieldWidth =
            math.max(width / 2, math.min(minFieldWidth, available));
        return Row(
          children: [
            SizedBox(width: fieldWidth, child: field),
            if (!blank) Expanded(child: hint),
          ],
        );
      },
    );
  }
}
