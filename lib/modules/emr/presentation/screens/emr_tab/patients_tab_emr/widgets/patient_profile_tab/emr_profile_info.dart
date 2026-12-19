import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

// Read-only building blocks for the patient profile tabs (Demographics,
// Insurance, Physician Info, Orders, Initial Contact).
//
// Everything in those tabs is entered in RIS; EMR only shows it. So the tabs
// draw it the way RIS draws a section after it is saved: a label on the left,
// the value as plain text on the right, in a few columns — no input boxes,
// no checkboxes, nothing that looks clickable. Ticked/unticked items read
// "Yes" / "No", like the Rehospitalization Risk popup.

/// One label and its value in a read-only profile section.
@immutable
class EmrInfoItem {
  final String label;
  final String? _text;
  final ValueListenable<TextEditingValue>? _field;
  final bool? _yes;

  /// A value known now.
  const EmrInfoItem.text(this.label, String? value)
      : _text = value,
        _field = null,
        _yes = null;

  /// A value held in a controller the tab fills after its data loads.
  const EmrInfoItem.field(this.label, ValueListenable<TextEditingValue> controller)
      : _text = null,
        _field = controller,
        _yes = null;

  /// A ticked / unticked item, shown as "Yes" or "No".
  const EmrInfoItem.yesNo(this.label, bool yes)
      : _text = null,
        _field = null,
        _yes = yes;

  bool get isYesNo => _yes != null;
}

/// "First Name*" → "First Name", "Zip:" → "Zip".
String emrInfoLabel(String raw) => raw.trim().replaceAll(RegExp(r'[\s*:]+$'), '');

/// One row: label on the left, value on the right.
class EmrInfoRow extends StatelessWidget {
  final EmrInfoItem item;

  const EmrInfoRow(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    final labelStyle = ThemeManagerDark.customTextStyle(context);
    final valueStyle = ThemeManagerDarkFont.customTextStyle(context);
    final field = item._field;

    Widget value;
    if (item._yes != null) {
      final yes = item._yes!;
      value = Text(
        yes ? 'Yes' : 'No',
        style: yes
            ? valueStyle.copyWith(color: ColorManager.blueprime, fontWeight: FontWeight.w700)
            : valueStyle,
      );
    } else if (field != null) {
      value = ValueListenableBuilder<TextEditingValue>(
        valueListenable: field,
        builder: (context, v, _) => Text(orEmpty(v.text), style: valueStyle),
      );
    } else {
      value = Text(orEmpty(item._text), style: valueStyle);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: Text(emrInfoLabel(item.label), style: labelStyle)),
        const SizedBox(width: 12),
        Expanded(flex: 7, child: value),
      ],
    );
  }
}

/// Items laid out in [columns] columns, filled top to bottom then left to
/// right, like the RIS saved Physician Info page.
class EmrInfoGrid extends StatelessWidget {
  final List<EmrInfoItem> items;
  final int columns;

  const EmrInfoGrid({super.key, required this.items, this.columns = 3});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final perColumn = (items.length / columns).ceil();
    final groups = <List<EmrInfoItem>>[
      for (var start = 0; start < items.length; start += perColumn)
        items.sublist(start, (start + perColumn).clamp(0, items.length)),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var c = 0; c < columns; c++) ...[
          if (c > 0) const SizedBox(width: 40),
          Expanded(
            child: c < groups.length
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < groups[c].length; i++) ...[
                        if (i > 0) const SizedBox(height: 15),
                        EmrInfoRow(groups[c][i]),
                      ],
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

/// A small sub-heading inside a section ("Emergency Contact", "Subscriber").
class EmrInfoSubheading extends StatelessWidget {
  final String text;

  const EmrInfoSubheading(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: ThemeManagerDark.customTextStyle(context).copyWith(color: ColorManager.blueprime),
      ),
    );
  }
}
