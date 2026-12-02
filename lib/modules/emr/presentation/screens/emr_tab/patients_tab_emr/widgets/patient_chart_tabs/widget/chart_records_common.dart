import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// Shown when a chart section could not be loaded and there is nothing
/// cached to show instead.
class ChartErrorState extends StatelessWidget {
  const ChartErrorState({super.key, required this.what, required this.onRetry});
  final String what;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 34, color: EmrC.missed),
            const SizedBox(height: 8),
            Text('Could not load $what', style: emrT(13, FontWeight.w500, EmrC.ink2)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ]),
        ),
      );
}

/// A pill filter with a count ("Active 4"), used above the chart tables.
class ChartCountPill extends StatelessWidget {
  const ChartCountPill({super.key, required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? EmrC.brand : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? EmrC.brand : EmrC.cardBorder),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: emrT(13, FontWeight.w600, selected ? Colors.white : EmrC.ink2)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: selected ? Colors.white.withValues(alpha: .25) : EmrC.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count', style: emrT(11, FontWeight.w700, selected ? Colors.white : EmrC.ink3)),
            ),
          ]),
        ),
      );
}

/// "-" for a missing value.
String dash(String? v) => (v == null || v.isEmpty) ? '-' : v;
