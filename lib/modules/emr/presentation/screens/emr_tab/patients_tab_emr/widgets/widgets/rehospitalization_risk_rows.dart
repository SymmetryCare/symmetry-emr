import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';

/// Risk factors that apply: app blue. 5+ of them = high risk: orange, the
/// colour the header uses for "High".
Color get _presentColor => ColorManager.blueprime;
const Color _highRiskColor = Colors.orange;
const int _highRiskFrom = 5;

/// The score as a tinted pill: orange with "High risk" at 5+, blue below.
class RehospRiskScorePill extends StatelessWidget {
  final int score;

  const RehospRiskScorePill({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final high = score >= _highRiskFrom;
    final color = high ? _highRiskColor : _presentColor;
    return Container(
      key: const ValueKey('rehosp-score'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$score',
            style: TextStyle(fontSize: FontSize.s14, fontWeight: FontWeight.w700, color: color),
          ),
          if (high) ...[
            const SizedBox(width: 6),
            Text(
              'High risk',
              style: TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ],
      ),
    );
  }
}

/// One risk factor, shown as information rather than a checkbox: a factor
/// that applies gets a blue tick in a circle on a light blue row; one that
/// doesn't gets an empty grey circle and grey text. Nothing can be tapped.
class RehospRiskFactorRow extends StatelessWidget {
  final String label;
  final bool checked;

  const RehospRiskFactorRow({super.key, required this.label, required this.checked});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppPadding.p6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: checked ? _presentColor.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            key: ValueKey('rehosp-box-$label'),
            width: 16,
            height: 16,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: checked ? _presentColor : Colors.transparent,
              border: checked ? null : Border.all(color: const Color(0xFFCFCFCF), width: 1.5),
            ),
            child: checked ? const Icon(Icons.check_rounded, size: 12, color: Colors.white) : null,
          ),
          const SizedBox(width: AppSize.s8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s12,
                fontWeight: checked ? FontWeight.w600 : FontWeight.w400,
                color: checked ? ColorManager.textBlack : const Color(0xFF8A8A8A),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
