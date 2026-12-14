import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// A one-line value in the patient header ("Special Precautions : Oxygen in
/// use: no smok…"). When the text is cut off, hovering shows the whole text
/// in a tooltip and clicking opens it in a small popup. When it fits, it is
/// plain text with no hover or click.
class HeaderDetailValue extends StatelessWidget {
  /// The row's label, used as the popup title.
  final String label;
  final String value;
  final TextStyle style;

  const HeaderDetailValue({
    super.key,
    required this.label,
    required this.value,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final text = Text(
        value,
        style: style,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      );
      if (!_isCutOff(context, constraints.maxWidth)) return text;

      return Tooltip(
        message: value,
        waitDuration: const Duration(milliseconds: 300),
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: TextStyle(
          fontFamily: AppFont.family,
          fontSize: FontSize.s12,
          height: 1.4,
          color: ColorManager.textBlack,
        ),
        decoration: BoxDecoration(
          color: ColorManager.white,
          border: Border.all(color: Colors.black),
          borderRadius: BorderRadius.circular(8),
        ),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showDialog(
              context: context,
              builder: (_) => HeaderDetailFullTextPopup(label: label, value: value),
            ),
            child: text,
          ),
        ),
      );
    });
  }

  bool _isCutOff(BuildContext context, double maxWidth) {
    if (!maxWidth.isFinite) return false;
    final painter = TextPainter(
      text: TextSpan(text: value, style: DefaultTextStyle.of(context).style.merge(style)),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: maxWidth);
    final cut = painter.didExceedMaxLines;
    painter.dispose();
    return cut;
  }
}

/// The whole value of a header row, opened by clicking a cut-off value.
class HeaderDetailFullTextPopup extends StatelessWidget {
  final String label;
  final String value;

  const HeaderDetailFullTextPopup({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorManager.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Colors.black),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: AppFont.family,
                        fontSize: FontSize.s14,
                        fontWeight: FontWeight.w700,
                        color: ColorManager.textBlack,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    splashRadius: 18,
                    icon: Icon(Icons.close, size: 20, color: ColorManager.blackfaint),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      value,
                      style: TextStyle(
                        fontFamily: AppFont.family,
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                        color: ColorManager.textBlack,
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
