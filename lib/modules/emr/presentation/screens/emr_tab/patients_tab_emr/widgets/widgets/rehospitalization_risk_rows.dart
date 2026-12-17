import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// Risk factors that apply: app blue. 5+ of them = high risk: orange, the
/// colour the header uses for "High".
Color get _presentColor => ColorManager.blueprime;
const Color _highRiskColor = Colors.orange;
const int rehospHighRiskFrom = 5;

const Color _border = Color(0xFFE3E3E3);
const Color _headerFill = Color(0xFFE8F4F8);

/// The score as a tinted pill: orange with "High risk" at 5+, blue below.
class RehospRiskScorePill extends StatelessWidget {
  final int score;

  const RehospRiskScorePill({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final high = score >= rehospHighRiskFrom;
    final color = high ? _highRiskColor : _presentColor;
    final style = BlueButtonTextConst.customTextStyle(context).copyWith(color: color);
    return Container(
      key: const ValueKey('rehosp-score'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$score', style: style),
          if (high) ...[
            const SizedBox(width: 6),
            Text('High risk', style: style),
          ],
        ],
      ),
    );
  }
}

/// A read-only table of risk factors: a header row, then one row per factor
/// with its answer written out as "Yes" / "No". No ticks or boxes, so nothing
/// looks like it can be clicked.
class RehospRiskFactorTable extends StatelessWidget {
  final List<({String label, bool present})> factors;

  const RehospRiskFactorTable({super.key, required this.factors});

  @override
  Widget build(BuildContext context) {
    final heading = SMTextfieldHeadings.customTextStyle(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: _headerFill,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text('Risk Factor', style: heading)),
                SizedBox(width: _answerWidth, child: Text('Present', style: heading, textAlign: TextAlign.center)),
              ],
            ),
          ),
          for (var i = 0; i < factors.length; i++)
            RehospRiskFactorRow(
              label: factors[i].label,
              present: factors[i].present,
              last: i == factors.length - 1,
            ),
        ],
      ),
    );
  }
}

const double _answerWidth = 64;

/// One factor as a plain table row: the label, then "Yes" (blue, bold) or
/// "No" (grey). Nothing can be tapped.
class RehospRiskFactorRow extends StatelessWidget {
  final String label;
  final bool present;
  final bool last;

  const RehospRiskFactorRow({
    super.key,
    required this.label,
    required this.present,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final body = NumberTExtFieldLegalDoc.customTextStyle(context).copyWith(
      fontSize: FontSize.s13,
      height: 1.35,
      color: present ? ColorManager.textBlack : ColorManager.mediumgrey,
      fontWeight: present ? FontWeight.w600 : FontWeight.w500,
    );
    final answer = NumberTExtFieldLegalDoc.customTextStyle(context).copyWith(
      fontSize: FontSize.s13,
      color: present ? _presentColor : ColorManager.mediumgrey,
      fontWeight: present ? FontWeight.w700 : FontWeight.w500,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: body)),
          SizedBox(
            width: _answerWidth,
            child: Text(
              present ? 'Yes' : 'No',
              key: ValueKey('rehosp-answer-$label'),
              style: answer,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
