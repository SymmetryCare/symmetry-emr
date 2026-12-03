import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// "AI Summary" dialog opened from the AI Summary link in the patient chart
/// tabs (Patient Data, notes screens, …).
///
/// Static text for now.
/// TODO(backend): pass the real AI summary in [summary] once an API exists.
class PatientsDataSummaryPopup extends StatelessWidget {
  final String title;
  final String summary;

  const PatientsDataSummaryPopup({
    super.key,
    this.title = 'AI Summary',
    this.summary = _staticSummary,
  });

  static const String _loremParagraph =
      "Lorem Ipsum is simply dummy text of the printing and typesetting "
      "industry. Lorem Ipsum has been the industry's standard dummy text ever "
      "since the 1500s, when an unknown printer took a galley of type and "
      "scrambled it to make a type specimen book.";

  static const String _staticSummary =
      '$_loremParagraph\n$_loremParagraph\n$_loremParagraph';

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(12);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Container(
          decoration: BoxDecoration(
            color: ColorManager.white,
            borderRadius: const BorderRadius.all(radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Blue title bar ──
              Container(
                height: 40,
                padding: const EdgeInsets.only(left: 16, right: 4),
                decoration: BoxDecoration(
                  color: ColorManager.bluebottom,
                  borderRadius:
                      const BorderRadius.only(topLeft: radius, topRight: radius),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: PopupBlueBarText.customTextStyle(context),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      splashRadius: 18,
                      icon: Icon(Icons.close,
                          color: ColorManager.white, size: 22),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // ── Summary text ──
              Flexible(
                child: ScrollConfiguration(
                  behavior:
                      const ScrollBehavior().copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 8),
                    child: Text(
                      summary,
                      textAlign: TextAlign.justify,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: ColorManager.mediumgrey,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Back button ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
                child: SizedBox(
                  width: 82,
                  height: 26,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: ColorManager.bluebottom),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Back',
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w700,
                        color: ColorManager.bluebottom,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
