import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
export 'emr_scrollbar.dart';
export 'emr_column_sort.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

/// The look of the RIS screens (calendar, patient lists, dashboard cards),
/// ported so the EMR screens use the same colours, text and card shapes.
/// Values are taken from RIS's `ris_visit_calendar.dart`, `ris_table_header.dart`
/// and `ris_shimmer.dart`.
class EmrC {
  EmrC._();
  static const ink = Color(0xff1f2a37);
  static const ink2 = Color(0xff4b5563);
  static const ink3 = Color(0xff8a94a3);
  static const line = Color(0xffe6ebf1);
  static const brand = Color(0xff1f8fd0);
  static const soft = Color(0xfff5f8fb);
  static const cardBorder = Color(0xFFE0E0E0);
  static const cardHeader = Color(0xFFF1F6FC);
  static const completed = Color(0xff15a37f);
  static const onTheWay = Color(0xffe0812b);
  static const missed = Color(0xffd64545);
  static const scheduled = Color(0xff1f8fd0);
}

TextStyle emrT(double size, [FontWeight weight = FontWeight.w400, Color color = EmrC.ink]) =>
    TextStyle(fontSize: size, fontWeight: weight, color: color, decoration: TextDecoration.none);

/// The app's popup text (Approve / Reject / Missed Visit popups), for
/// popups built on DialogueTemplate.
class EmrAppText {
  /// Field labels and questions ("Reason for Rejection").
  static TextStyle get label =>
      TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: ColorManager.mediumgrey);

  /// Typed values and body sentences.
  static TextStyle get value => TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey);

  /// Placeholder text.
  static TextStyle get hint => TextStyle(fontSize: FontSize.s12, color: ColorManager.faintGrey);
}

/// The app's popup text box (Reject's "Add Note To Scheduler", Missed
/// Visit): 6 px corners, grey border, blue when focused, 12 px text. Use
/// with `style: EmrAppText.value` and a label in [EmrAppText.label].
InputDecoration emrFieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: EmrAppText.hint,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.black45),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: ColorManager.blueprime),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
    );

/// One type scale for the dialogs that open from the dashboard cards
/// (New Visit Requests, Recerts/Reassessments/Supervisory, Waiting for Auth,
/// Late and Today's Documentation, Needs Correction), so every table in them
/// reads the same. Values are those of Late / Today's Documentation
/// (late_documentation_view.dart). Sizes are design px times the dialog's `scale`; clamp that
/// scale with [kEmrDialogMaxScale] so text stops growing at the same size in
/// every dialog. Font: the app theme's Fira Sans.
class EmrDialogText {
  static const ink = Color(0xFF686464);

  /// Grey column headings in the light-blue header row.
  static TextStyle header(double scale) => _t(10 * scale, FontWeight.w600);

  /// Tab labels (Recert/DC, Reassessments, ...).
  static TextStyle tab(double scale) => _t(10 * scale, FontWeight.w600);

  /// Patient name in the first column.
  static TextStyle name(double scale) => _t(10 * scale, FontWeight.w600);

  /// MRN, date of birth/age and other lines under the name.
  static TextStyle detail(double scale) => _t(9 * scale);

  /// Diagnosis under the patient (light).
  static TextStyle diagnosis(double scale) => _t(9 * scale, FontWeight.w300);

  /// Values in the other columns (semibold, as in Late Documentation).
  static TextStyle cell(double scale, {Color color = ink, FontWeight weight = FontWeight.w600}) =>
      _t(9 * scale, weight, color);

  /// Search box text.
  static TextStyle search(double scale) => _t(10 * scale);

  static TextStyle _t(double size, [FontWeight weight = FontWeight.w400, Color color = ink]) =>
      TextStyle(fontSize: size, height: 1.4, fontWeight: weight, color: color, decoration: TextDecoration.none);
}

/// How much bigger text is in every popup opened from the six dashboard
/// cards (and the popups opened inside them) than elsewhere: about +1 px
/// on their 12-15 px text.
const double kEmrCardPopupTextBoost = 1.08;

/// Applies [kEmrCardPopupTextBoost] to [child]'s text. Use through
/// [showEmrCardDialog].
class EmrCardPopupText extends StatelessWidget {
  const EmrCardPopupText({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * kEmrCardPopupTextBoost),
      ),
      child: child,
    );
  }
}

/// Side margin of the large dashboard card popups: 200 px on wide screens,
/// less on smaller ones so the (+1) text keeps its room.
double emrCardPopupSideMargin(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * .08).clamp(40.0, 200.0).toDouble();

/// [showDialog] for the dashboard card popups and every popup they open, so
/// all of them share the same (+1) text size.
Future<T?> showEmrCardDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
}) =>
    showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (dialogContext) => EmrCardPopupText(child: builder(dialogContext)),
    );

/// Largest text/layout scale for dashboard card dialogs (see [EmrDialogText]).
const double kEmrDialogMaxScale = 1.35;

/// Dashboard card dialogs shrink with the screen ([scale] below
/// [kEmrDialogMaxScale]), and their text shrank with them until it was much
/// smaller than the dashboard's. This keeps the text at its full size (what
/// a large screen shows, about the dashboard's 12-14 px) and lets only the
/// layout shrink: the text alone is scaled back up by max / [scale].
class EmrDialogFullText extends StatelessWidget {
  const EmrDialogFullText({super.key, required this.scale, required this.child});

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final boost = scale <= 0 ? 1.0 : kEmrDialogMaxScale / scale;
    if (boost <= 1.001) return child;
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * boost),
      ),
      child: child,
    );
  }
}

/// Where a visit stands, for its colour and label (RIS `CalendarVisitStatus`).
enum EmrVisitStatus { completed, onTheWay, missed, scheduled }

EmrVisitStatus emrVisitStatus({bool completed = false, bool missed = false, bool onWay = false}) {
  if (completed) return EmrVisitStatus.completed;
  if (onWay) return EmrVisitStatus.onTheWay;
  if (missed) return EmrVisitStatus.missed;
  return EmrVisitStatus.scheduled;
}

({String label, Color color}) emrStatusLook(EmrVisitStatus s) => switch (s) {
      EmrVisitStatus.completed => (label: 'Completed', color: EmrC.completed),
      EmrVisitStatus.onTheWay => (label: 'In progress', color: EmrC.onTheWay),
      EmrVisitStatus.missed => (label: 'Missed', color: EmrC.missed),
      EmrVisitStatus.scheduled => (label: 'Scheduled', color: EmrC.scheduled),
    };

/// A patient photo (network image) in a circle; the initials only while it
/// has no photo, fails to load, or is loading (a shimmer, like RIS).
class EmrAvatar extends StatelessWidget {
  const EmrAvatar({super.key, required this.url, required this.name, this.radius = 20, this.color = EmrC.brand});

  final String? url;
  final String name;
  final double radius;
  final Color color;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: .15), shape: BoxShape.circle),
      child: Text(initialsOf(name), style: emrT(radius * .72, FontWeight.w700, color)),
    );
    final u = url ?? '';
    if (u.isEmpty || !u.startsWith('http')) return fallback;
    // Shimmer circle until the photo is decoded, then the photo fades in.
    return EmrFadeInImage(url: u, size: size, error: fallback);
  }
}

/// A list row as a RIS card: white, rounded, a thicker bottom edge, a soft
/// shadow, and an optional coloured bar on the left ([accent]).
BoxDecoration emrRowCardDecoration({Color? accent}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: const Border(
        bottom: BorderSide(color: EmrC.cardBorder, width: 3),
        left: BorderSide(color: EmrC.cardBorder),
        right: BorderSide(color: EmrC.cardBorder),
        top: BorderSide(color: EmrC.cardBorder),
      ),
      boxShadow: const [BoxShadow(color: Color(0x0F101828), blurRadius: 4, offset: Offset(0, 1))],
    );

/// A dashboard card: white, 12px radius, hairline border, faint shadow.
BoxDecoration emrCardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: EmrC.cardBorder),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
    );

/// The pale blue title strip across the top of a dashboard card.
class EmrCardHeader extends StatelessWidget {
  const EmrCardHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        height: 35,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: const BoxDecoration(
          color: EmrC.cardHeader,
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Row(children: [
          Expanded(child: Center(child: Text(title, style: emrT(13, FontWeight.w600, EmrC.ink)))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// The discipline tag colour: the employee type's own colour (as RIS uses),
/// a neutral grey when it has none.
Color emrDisciplineColor(String? hex) {
  final h = (hex ?? '').replaceAll('#', '').trim();
  final v = int.tryParse(h.length == 6 ? 'ff$h' : h, radix: 16);
  return v == null || h.isEmpty ? const Color(0xff8a94a3) : Color(v);
}

/// "7:00-7:15 AM" (or "11:30 AM-12:15 PM" across noon): a compact time range.
String emrCompactRange(DateTime a, DateTime b) {
  String t(DateTime d, {bool ampm = true}) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')}${ampm ? ' ${d.hour < 12 ? 'AM' : 'PM'}' : ''}';
  }
  final same = (a.hour < 12) == (b.hour < 12);
  return same ? '${t(a, ampm: false)}–${t(b)}' : '${t(a)}–${t(b)}';
}

/// A small coloured pill ("Admitted", "Missed"...).
class EmrChip extends StatelessWidget {
  const EmrChip(this.text, this.color, {super.key, this.filled = false});
  final String text;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: emrT(11, FontWeight.w600, filled ? Colors.white : color)),
      );
}

/// The Day/Week style switch of RIS: a pale track with a white selected pill.
class EmrSegmented extends StatelessWidget {
  const EmrSegmented({super.key, required this.options, required this.value, required this.onChanged});
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: const Color(0xffe9eef4), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final o in options)
            InkWell(
              onTap: () => onChanged(o),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: value == o ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(o, style: emrT(13, FontWeight.w600, value == o ? EmrC.ink : EmrC.ink2)),
              ),
            ),
        ]),
      );
}

/// The legend of the visit colours (Completed / In progress / Missed / Scheduled).
class EmrStatusLegend extends StatelessWidget {
  const EmrStatusLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 12, runSpacing: 6, children: [
        for (final s in EmrVisitStatus.values)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle, size: 9, color: emrStatusLook(s).color),
            const SizedBox(width: 4),
            Text(emrStatusLook(s).label, style: emrT(12, FontWeight.w500, EmrC.ink2)),
          ]),
      ]);
}

/// The previous / label / next date navigator, RIS style (outlined, rounded).
class EmrDateNav extends StatelessWidget {
  const EmrDateNav({super.key, required this.label, required this.onPrev, required this.onNext, this.width = 190});
  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: EmrC.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          InkWell(
            onTap: onPrev,
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
            child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.chevron_left, size: 20, color: EmrC.ink2)),
          ),
          Container(width: 1, height: 22, color: EmrC.line),
          SizedBox(
            width: width,
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calendar_month_outlined, size: 15, color: EmrC.brand),
                const SizedBox(width: 6),
                Text(label, style: emrT(13, FontWeight.w600, EmrC.ink)),
              ]),
            ),
          ),
          Container(width: 1, height: 22, color: EmrC.line),
          InkWell(
            onTap: onNext,
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
            child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.chevron_right, size: 20, color: EmrC.ink2)),
          ),
        ]),
      );
}

/// "Today" outlined button, RIS toolbar style.
class EmrTodayButton extends StatelessWidget {
  const EmrTodayButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: EmrC.ink2,
          side: const BorderSide(color: EmrC.line),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text('Today', style: emrT(13, FontWeight.w600, EmrC.ink2)),
      );
}

/// Empty state, RIS style: a soft icon and a line of text.
class EmrEmptyState extends StatelessWidget {
  const EmrEmptyState(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 34, color: const Color(0xffc4ccd6)),
          const SizedBox(height: 8),
          Text(text, style: emrT(13, FontWeight.w500, EmrC.ink3)),
        ]),
      );
}

/// The grey title bar over a table (RIS `RisTableHeader`): translucent grey,
/// 12px radius, 40px high, white bold titles.
class EmrTableBar extends StatelessWidget {
  const EmrTableBar({super.key, required this.child, this.leftPadding = 16, this.rightPadding = 16});
  final Widget child;
  final double leftPadding;
  final double rightPadding;

  static final Color color = const Color(0xFF686464).withValues(alpha: 0.46);

  static TextStyle get titleStyle => emrT(14, FontWeight.w600, Colors.white);

  @override
  Widget build(BuildContext context) => Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 6),
        padding: EdgeInsets.only(left: leftPadding, right: rightPadding),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: child,
      );
}
