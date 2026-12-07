import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/missed_visit_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// Visit Details: what the clinician filled in on Miss Visit, with the text
/// typed for any "Other" option.
class MissedVisitSummary extends StatelessWidget {
  const MissedVisitSummary({super.key, required this.info});

  final MissedVisitInfo info;

  @override
  Widget build(BuildContext context) {
    final when = [
      if (info.notificationDate case final DateTime d) usDate(d),
      if (info.notificationTime case final String t) t,
    ].join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3F3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF1C9C9)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_busy_outlined, size: 16, color: EmrC.missed),
          const SizedBox(width: 6),
          Text('Missed Visit', style: emrT(12.5, FontWeight.w600, EmrC.missed)),
          if (info.isAttemptedVisit) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF1C9C9)),
              ),
              child: Text('Attempted Visit', style: emrT(10.5, FontWeight.w500, EmrC.ink2)),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        _Line('Reason', info.reason),
        _Line('Actions taken', info.actionLabels.join(', ')),
        _Line('Notified', info.individualLabels.join(', ')),
        _Line('Method(s)', info.methodLabels.join(', ')),
        _Line('Notified on', when),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: Text('$label:', style: emrT(12, FontWeight.w600, EmrC.ink))),
        Expanded(child: Text(value, style: emrT(12, FontWeight.w400, EmrC.ink2))),
      ]),
    );
  }
}
