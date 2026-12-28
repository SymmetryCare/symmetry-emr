import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import 'lupa_rules.dart';

/// The LUPA warning on a calendar that plans visits (task 2.6), shown while
/// a 30-day period has too few of them and gone once it has enough. Nothing
/// without [risks].
class LupaWarning extends StatelessWidget {
  const LupaWarning(this.risks, {super.key, this.margin = EdgeInsets.zero});

  final List<LupaRisk> risks;
  final EdgeInsets margin;

  static const _line = Color(0xFFE59A1A);
  static const _ink = Color(0xFF7A4B00);

  @override
  Widget build(BuildContext context) {
    if (risks.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3DC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _line.withValues(alpha: .45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 18, color: _line),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(
                    text: 'Heads up, this creates a LUPA. ',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: '${risks.map((r) => r.text).join(' · ')}.'),
              ]),
              style: const TextStyle(fontSize: 12, height: 1.35, color: _ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Heads up, this creates a LUPA. Change your frequency?" before leaving a
/// calendar with [risks]. True to leave it as it is, false to go on changing
/// it. Not a hard stop.
Future<bool> confirmLupa(BuildContext context, List<LupaRisk> risks) async {
  if (risks.isEmpty) return true;
  final keep = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => ConfirmPopup(
      title: 'Heads up, this creates a LUPA',
      message: '${risks.map((r) => r.text).join('\n')}\n'
          'Change your frequency?',
      confirmText: 'Change',
      onConfirm: () => Navigator.of(dialogContext).pop(false),
      // Not Cancel: closing the popup with X goes on changing, too.
      showCancel: false,
      secondaryText: 'Keep it',
      onSecondary: () => Navigator.of(dialogContext).pop(true),
    ),
  );
  return keep ?? false;
}
