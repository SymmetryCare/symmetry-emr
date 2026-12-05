import 'dart:ui';
//
// class FontWeightManager {
//   static const FontWeight light = FontWeight.w200;
//   static const FontWeight lightbold = FontWeight.w300;
//   static const FontWeight regular = FontWeight.w400;
//   static const FontWeight medium = FontWeight.w500;
//   static const FontWeight semiBold = FontWeight.w600;
//   static const FontWeight bold = FontWeight.w700;
//   static const FontWeight extrabold = FontWeight.w800;
// }

/// The one font the whole app uses: Fira Sans, bundled in pubspec.yaml under
/// this family name with every weight (200–800) and italic. The theme sets
/// it once in main.dart; anything that names a font must use this constant,
/// not `GoogleFonts.firaSans()` (that loads one weight only, so bold draws
/// as regular) and not another family.
class AppFont {
  static const String family = 'Fira_Sans';
}

class FontSize {
  static const double s7 = 7.0;
  static const double s9 = 9.0;
  static const double s10 = 10.0;
  static const double s11 = 11.0;
  static const double s13 = 13.0;
  static const double s12 = 12.0;
  static const double s14 = 14.0;
  static const double s14p = 14.5;
  static const double s15 = 15.0;
  static const double s16 = 16.0;
  static const double s17 = 17.0;
  static const double s18 = 18.0;
  static const double s20 = 20.0;
  static const double s22 = 22.0;
  static const double s24 = 24.0;
  static const double s28 = 28.0;
  static const double s30 = 30.0;
  static const double s64 = 64.0;
  static const double s32 = 32.0;
}
