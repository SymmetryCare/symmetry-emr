import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';

/// One line of care-team tags (RN, PT, OT …) that never overflows.
///
/// Shows as many tags as fit the width, then a "+N" chip. Hovering the chip
/// shows every tag; clicking it opens the same list in a small popup (for
/// touch screens). With no tags it shows a grey "N/A" tag.
class CareTeamTagsRow extends StatelessWidget {
  final List<String> tags;

  const CareTeamTagsRow({super.key, required this.tags});

  static const double _gap = 3;

  // Must match CareTeamTagEMR.
  static const double _tagHPadding = 12;
  static const TextStyle _tagTextStyle =
      TextStyle(fontSize: FontSize.s10, fontWeight: FontWeight.w600);

  // The "+N" is plain text, a little bigger than the tags.
  static const TextStyle _moreTextStyle =
      TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w600);
  static const double _moreHPadding = 2;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return const CareTeamTagEMR(kEmptyValue, color: Colors.grey);
    }
    return LayoutBuilder(builder: (context, constraints) {
      final shown = visibleCount(
        tagWidths: [
          for (final t in tags) _textWidth(context, t, _tagTextStyle, _tagHPadding)
        ],
        moreWidth: (hidden) =>
            _textWidth(context, '+$hidden', _moreTextStyle, _moreHPadding),
        maxWidth: constraints.maxWidth,
        gap: _gap,
      );
      final hidden = tags.length - shown;
      final children = <Widget>[
        for (var i = 0; i < shown; i++) CareTeamTagEMR(tags[i]),
        if (hidden > 0) _MoreTagsChip(count: hidden, tags: tags),
      ];
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: _gap),
            children[i],
          ],
        ],
      );
    });
  }

  double _textWidth(
      BuildContext context, String label, TextStyle style, double hPadding) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    // +1 so sub-pixel rounding can't overflow the row.
    final width = painter.width + hPadding + 1;
    painter.dispose();
    return width;
  }

  /// How many tags to show so they plus the "+N" chip (when some are hidden)
  /// fit [maxWidth]. Returns all of them when they all fit.
  @visibleForTesting
  static int visibleCount({
    required List<double> tagWidths,
    required double Function(int hidden) moreWidth,
    required double maxWidth,
    double gap = _gap,
  }) {
    final n = tagWidths.length;
    if (!maxWidth.isFinite) return n;
    final all = tagWidths.fold<double>(0, (a, w) => a + w) + gap * (n - 1);
    if (all <= maxWidth) return n;
    for (var k = n - 1; k >= 0; k--) {
      var used = moreWidth(n - k);
      for (var i = 0; i < k; i++) {
        used += tagWidths[i] + gap;
      }
      if (used <= maxWidth) return k;
    }
    return 0;
  }
}

class _MoreTagsChip extends StatelessWidget {
  final int count;
  final List<String> tags;

  const _MoreTagsChip({required this.count, required this.tags});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      waitDuration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      richMessage: WidgetSpan(child: _AllTags(tags: tags)),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showDialog(
            context: context,
            builder: (_) => _AllTagsPopup(tags: tags),
          ),
          // Plain "+N" text, no box.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CareTeamTagsRow._moreHPadding / 2),
            child: Text(
              '+$count',
              style: CareTeamTagsRow._moreTextStyle
                  .copyWith(color: ColorManager.blueprime),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Care Team" title + every tag, wrapping onto more lines.
class _AllTags extends StatelessWidget {
  final List<String> tags;
  const _AllTags({required this.tags});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Care Team',
            style: TextStyle(
              fontFamily: AppFont.family,
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w700,
              color: ColorManager.textBlack,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [for (final t in tags) CareTeamTagEMR(t)],
          ),
        ],
      ),
    );
  }
}

class _AllTagsPopup extends StatelessWidget {
  final List<String> tags;
  const _AllTagsPopup({required this.tags});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorManager.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Close',
              splashRadius: 18,
              icon: Icon(Icons.close, size: 20, color: ColorManager.blackfaint),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _AllTags(tags: tags),
            ),
          ],
        ),
      ),
    );
  }
}
