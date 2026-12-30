import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
// ── Shared details dialog for the ⓘ icons in POC rows ─────────────────────────
Future<void> showPocDetailsDialog(
  BuildContext context, {
  required List<MapEntry<String, String>> rows,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        'Details',
        style: TextStyle(
          fontSize: FontSize.s14,
          fontWeight: FontWeight.w700,
          color: ColorManager.darkgrey,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final row in rows) ...[
              Text(
                row.key,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w700,
                  color: ColorManager.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                orEmpty(row.value),
                style: TextStyle(
                  fontSize: FontSize.s12,
                  color: ColorManager.darkgrey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

// ── Data model for each row in SectionChildPocData ───────────────────────────
class PocDataItem {
  final String text;
  final String date;
  const PocDataItem({required this.text, required this.date});
}

class SectionHeaderPOC extends StatelessWidget {
  final String label;
  /// Tap on the blue "+"; null keeps it a plain icon.
  final VoidCallback? onAdd;
  /// Label colour; defaults to medium grey.
  final Color? labelColor;
  /// true puts the "+" right after the label instead of at the far end.
  final bool compact;
  const SectionHeaderPOC({
    super.key,
    required this.label,
    this.onAdd,
    this.labelColor,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final plus = Container(
      width: AppSize.s22,
      height: AppSize.s22,
      decoration: BoxDecoration(
        color: ColorManager.blueprime,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.add, size: 20, color: Colors.white),
    );
    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w700,
            color: labelColor ?? ColorManager.mediumgrey,
            letterSpacing: 0.4,
          ),
        ),
        if (compact) const SizedBox(width: AppSize.s12),
        onAdd == null
            ? plus
            : MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(onTap: onAdd, child: plus),
              ),
      ],
    );
  }
}


class SectionChildPocData extends StatelessWidget {
  final String title;
  final String formName;
  final String clinicianName;
  final String abbreviation;
  final String date;
  final Widget? child;
  final bool showBottomDivider;
  final List<PocDataItem> items;
  const SectionChildPocData({super.key,
    required this.title,
    this.child,
    required this.formName,
    required this.clinicianName,
    required this.date,
    required this.items,
    required this.abbreviation,
    this.showBottomDivider = true,});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: "Form Name : ",
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w700,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                  TextSpan(
                    text: formName,
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w500,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                ],
              ),
            ),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: "Clinician Name : ",
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w700,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                  TextSpan(
                    text: clinicianName,
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w500,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: "Abbreviation : ",
                        style: TextStyle(
                          fontSize: FontSize.s13,
                          fontWeight: FontWeight.w700,
                          color: ColorManager.darkgrey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10,),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: ColorManager.green,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    abbreviation,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: FontSize.s11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSize.s10,),
        Container(
          decoration: BoxDecoration(
            color: ColorManager.white,
            borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12)),
            border: Border(
              bottom: BorderSide(
                color: Colors.grey.shade300,
                width: 3,
              ),
              left: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
              right: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
              top: BorderSide(
                color: Colors.grey.shade300,
                width: 1,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row with green dot
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppPadding.p16, AppPadding.p14, AppPadding.p16, AppPadding.p10),
                child: Row(
                      children: [
                        Container(
                          width: AppSize.s8,
                          height: AppSize.s8,
                          decoration: BoxDecoration(
                            color: ColorManager.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSize.s10),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: FontSize.s13,
                            fontWeight: FontWeight.w700,
                            color: ColorManager.darkgrey,
                          ),
                        ),
                      ],
                    ),

              ),
              Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
              // ── Data rows (driven by items list) ──────────────────────
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final isLast = index == items.length - 1;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          AppPadding.p16, AppPadding.p12, AppPadding.p16, AppPadding.p12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 8,
                            child: Text(
                              item.text,
                              style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.darkgrey,
                                height: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSize.s20),
                          Expanded(
                            flex: 2,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Effective: ${item.date}',
                                    style: TextStyle(
                                      fontSize: FontSize.s12,
                                      color: ColorManager.grey,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSize.s10),
                                IconButton(
                                  tooltip: 'Details',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: Icon(Icons.info_outline,
                                      size: AppSize.s16, color: ColorManager.blueprime),
                                  onPressed: () => showPocDetailsDialog(
                                    context,
                                    rows: [
                                      MapEntry('Details', item.text),
                                      MapEntry('Effective', item.date),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
                  ],
                );
              }),
              if (showBottomDivider)
                Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
              Container(
                child: child,
              )
            ],
          ),
        ),
      ],
    );
  }
}



/// Header-strip colour of every Plan of Care table (from the ProHealth design).
const Color kPocHeaderBg = Color(0xFFE8F6FB);

// ── Plan of Care: "item | Start Effective Date | (i)" table ─────────────────
class PocDateRow {
  final String text;
  final String date;

  /// What the row stands for (a PocItem...), handed back to the table's
  /// onInfo so the ⓘ can show its history.
  final Object? data;

  /// Under the text: the row's order line (PocOrderLine).
  final Widget? below;
  const PocDateRow(this.text, this.date, {this.data, this.below});
}

/// Card with a light-blue header ([title] | Start Effective Date) and one row
/// per [rows] entry with an info icon. [footer] widgets (e.g.
/// [PocCollapsibleRow]s) sit under the rows inside the same card.
/// Under 520 px wide the date drops below the text.
class PocDateTable extends StatelessWidget {
  final String title;
  final List<PocDateRow> rows;
  final List<Widget> footer;
  final ValueChanged<PocDateRow>? onInfo;
  final double? maxWidth;

  /// Shown under the header when [rows] is empty.
  final String? emptyText;

  const PocDateTable({
    super.key,
    required this.title,
    required this.rows,
    this.footer = const [],
    this.onInfo,
    this.maxWidth,
    this.emptyText,
  });

  static const _flexText = 6, _flexDate = 3, _flexIcon = 1;

  @override
  Widget build(BuildContext context) {
    final card = LayoutBuilder(builder: (context, c) {
      final stacked = c.maxWidth < 520;
      final head = emrT(FontSize.s13, FontWeight.w600, EmrC.ink);
      return Container(
        decoration: emrCardDecoration(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: kPocHeaderBg,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p12, vertical: AppPadding.p10),
              child: stacked
                  ? Text(title, style: head)
                  : Row(children: [
                      Expanded(flex: _flexText, child: Text(title, style: head)),
                      Expanded(
                          flex: _flexDate,
                          child: Text('Start Effective Date',
                              style: head, textAlign: TextAlign.center)),
                      const Spacer(flex: _flexIcon),
                    ]),
            ),
            if (rows.isEmpty && emptyText != null)
              Padding(
                padding: const EdgeInsets.all(AppPadding.p14),
                child: Text(emptyText!,
                    style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
              ),
            for (int i = 0; i < rows.length; i++)
              _row(context, rows[i], stacked,
                  divider: i < rows.length - 1 || footer.isNotEmpty),
            ...footer,
          ],
        ),
      );
    });
    if (maxWidth == null || maxWidth!.isInfinite) return card;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth!), child: card),
    );
  }

  Widget _row(BuildContext context, PocDateRow r, bool stacked,
      {required bool divider}) {
    final text = emrT(FontSize.s12, FontWeight.w400, EmrC.ink2);
    final info = Tooltip(
      message: 'Details',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => onInfo != null
            ? onInfo!(r)
            : showPocDetailsDialog(
                context,
                rows: [
                  MapEntry('Details', r.text),
                  MapEntry('Effective', r.date),
                ],
              ),
        child: Icon(Icons.info_outline,
            size: IconSize.I20, color: ColorManager.blueprime),
      ),
    );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppPadding.p8),
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p4, vertical: AppPadding.p10),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: EmrC.line))
            : null,
      ),
      child: stacked
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.text, style: text),
                      if (r.below != null) r.below!,
                      const SizedBox(height: AppSize.s6),
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: 'Start Effective Date: ',
                            style: emrT(FontSize.s12, FontWeight.w600, EmrC.ink)),
                        TextSpan(
                            text: r.date,
                            style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
                      ])),
                    ],
                  ),
                ),
                const SizedBox(width: AppSize.s8),
                info,
              ],
            )
          : Row(
              children: [
                Expanded(
                    flex: _flexText,
                    child: r.below == null
                        ? Text(r.text, style: text, textAlign: TextAlign.justify)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.text, style: text, textAlign: TextAlign.justify),
                              r.below!,
                            ],
                          )),
                Expanded(
                    flex: _flexDate,
                    child: Text(r.date,
                        style: text, textAlign: TextAlign.center)),
                Expanded(flex: _flexIcon, child: Center(child: info)),
              ],
            ),
    );
  }
}

/// A row that opens to show [children] (Level 1 / Level 2 criteria…).
class PocCollapsibleRow extends StatefulWidget {
  final String title;
  final List<Widget> children;
  final bool initiallyExpanded;
  final bool showDivider;
  const PocCollapsibleRow({
    super.key,
    required this.title,
    this.children = const [],
    this.initiallyExpanded = false,
    this.showDivider = true,
  });

  @override
  State<PocCollapsibleRow> createState() => _PocCollapsibleRowState();
}

class _PocCollapsibleRowState extends State<PocCollapsibleRow> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppPadding.p8),
      decoration: BoxDecoration(
        border: widget.showDivider
            ? const Border(bottom: BorderSide(color: EmrC.line))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p4, vertical: AppPadding.p10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: emrT(FontSize.s13, FontWeight.w600, EmrC.ink)),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0 : 0.5,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(Icons.arrow_drop_up,
                        size: IconSize.I24, color: ColorManager.blueprime),
                  ),
                  const SizedBox(width: AppSize.s30),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppPadding.p4, 0, AppPadding.p4, AppPadding.p12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: widget.children,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// "•  text" line used inside expanded POC rows.
class PocBullet extends StatelessWidget {
  final String text;
  const PocBullet(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSize.s4),
        child: Text('•  $text',
            style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
      );
}

/// One table inside a [PocTableSection].
class PocTableData {
  final String title;
  final List<PocDateRow> rows;

  /// ⓘ handler; null keeps the plain details dialog.
  final ValueChanged<PocDateRow>? onInfo;
  const PocTableData(this.title, this.rows, {this.onInfo});
}

/// One Plan of Care section: red "LABEL (+)" header over one or more
/// [PocDateTable]s. The + opens [popup], or runs [onAdd] when given.
/// Used by DME/Supplies, Safety Measures, Allergies, Discharge Planning…
class PocTableSection extends StatelessWidget {
  final String label;
  final List<PocTableData> tables;
  final WidgetBuilder? popup;
  final VoidCallback? onAdd;
  final double maxWidth;

  /// Text of an empty table.
  final String emptyText;

  /// A section with a single table.
  PocTableSection({
    super.key,
    required this.label,
    required String title,
    required List<PocDateRow> rows,
    ValueChanged<PocDateRow>? onInfo,
    this.popup,
    this.onAdd,
    this.maxWidth = 560,
    this.emptyText = 'Nothing recorded yet.',
  }) : tables = [PocTableData(title, rows, onInfo: onInfo)];

  /// A section with several tables under one header.
  const PocTableSection.multi({
    super.key,
    required this.label,
    required this.tables,
    this.popup,
    this.onAdd,
    this.maxWidth = 560,
    this.emptyText = 'Nothing recorded yet.',
  });

  @override
  Widget build(BuildContext context) {
    final add = onAdd ??
        (popup == null
            ? null
            : () => showDialog(context: context, builder: popup!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeaderPOC(
          label: label,
          labelColor: ColorManager.red,
          compact: true,
          onAdd: add,
        ),
        for (final t in tables) ...[
          const SizedBox(height: AppSize.s12),
          PocDateTable(
            title: t.title,
            rows: t.rows,
            maxWidth: maxWidth,
            onInfo: t.onInfo,
            emptyText: emptyText,
          ),
        ],
      ],
    );
  }
}

/// Scrollable page of [PocTableSection]s with the standard POC padding.
class PocSectionsPage extends StatelessWidget {
  final List<PocTableSection> sections;
  const PocSectionsPage({super.key, required this.sections});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSize.s20),
            sections[i],
          ],
        ],
      ),
    );
  }
}
