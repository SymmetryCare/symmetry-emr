import 'package:flutter/material.dart';

/// The short code a visit type shows on the Today's Visits strip, from the
/// visit type's name (Establishment Manager → Visits): "OASIS RN Start Of
/// Care" → SOC, "OASIS RN Recert" → RECERT, "Speech Therapy Reassessment" →
/// REEVAL, "Skilled Nursing Visit Note" → REVISIT. Codes: SOC, ROC, RECERT,
/// DC, REEVAL, EVAL, SUP, PRN, MISSED, REVISIT; anything else gets its
/// initials. Same rules as the backend's `visitTypeCode` (alert-view.ts).
String visitTypeCode(String? typeOfVisit) {
  final t = (typeOfVisit ?? '').trim().toLowerCase();
  if (t.isEmpty) return '';
  if (t.contains('start of care') || t == 'soc') return 'SOC';
  if (t.contains('resumption') || t == 'roc') return 'ROC';
  if (t.contains('recert')) return 'RECERT';
  if (t.contains('discharge') || t == 'dc') return 'DC';
  if (t.contains('re-eval') || t.contains('reeval') || t.contains('reassess') || t.contains('re-assess')) {
    return 'REEVAL';
  }
  if (t.contains('eval') || t.contains('assessment')) return 'EVAL';
  if (t.contains('supervis')) return 'SUP';
  if (t.contains('prn')) return 'PRN';
  if (t.contains('missed')) return 'MISSED';
  if (t.contains('regular') ||
      t.contains('routine') ||
      t.contains('revisit') ||
      t.contains('follow') ||
      t.contains('visit note')) {
    return 'REVISIT';
  }
  return t.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty).map((w) => w[0]).join().toUpperCase();
}

/// The code on the Today's Visits strip: SOC, ROC, EVAL (a discipline's
/// evaluation), RECERT, REEVAL (reassessments / re-evaluations), DC
/// (discharge), PRN only for a visit booked as PRN (they are rare),
/// SUPERVISORY for a supervisory visit (its own note, not a revisit), and
/// REVISIT for every other (routine) visit. Each says which form Start Visit
/// opens: an evaluation is not labelled SOC, since it opens the evaluation
/// note, not the SOC OASIS. The full visit type stays in the tooltip.
String todayVisitStripCode(String? typeOfVisit) => switch (visitTypeCode(typeOfVisit)) {
      'SOC' => 'SOC',
      'ROC' => 'ROC',
      'EVAL' => 'EVAL',
      'RECERT' => 'RECERT',
      'REEVAL' => 'REEVAL',
      'DC' => 'DC',
      'PRN' => 'PRN',
      'SUP' => 'SUPERVISORY',
      _ => 'REVISIT',
    };

/// Strip colours of a visit type code (pastel strip, dark text), as in the
/// ProHealth Today's Visits design: SOC salmon, RECERT peach, PRN green.
({Color strip, Color text}) visitTypeColors(String code) => switch (code) {
      'SOC' => (strip: const Color(0xFFF8B9B2), text: const Color(0xFF7A2E26)),
      'ROC' => (strip: const Color(0xFFDCD4F7), text: const Color(0xFF3F3391)),
      'RECERT' => (strip: const Color(0xFFFCE0C2), text: const Color(0xFF8A4B0F)),
      'PRN' => (strip: const Color(0xFFDAF2A8), text: const Color(0xFF3D5A0B)),
      'REVISIT' => (strip: const Color(0xFFDDEBFB), text: const Color(0xFF1F4E87)),
      'EVAL' || 'REEVAL' => (strip: const Color(0xFFCFE4FA), text: const Color(0xFF16508C)),
      'SUP' || 'SUPERVISORY' => (strip: const Color(0xFFC9EEE7), text: const Color(0xFF145C50)),
      'DC' => (strip: const Color(0xFFE4E4E4), text: const Color(0xFF4A4A4A)),
      'MISSED' => (strip: const Color(0xFFF3D3D3), text: const Color(0xFF8C1D1D)),
      _ => (strip: const Color(0xFFDDEBFB), text: const Color(0xFF1F4E87)),
    };

/// Each of today's visits' place in the day (1 = first), by start time, so
/// "Visit# 1" stays the same whatever filter the list shows.
Map<int, int> visitOrderOfDay<T>(
  List<T> visits, {
  required int Function(T) id,
  required DateTime? Function(T) start,
}) {
  final sorted = [...visits]..sort((a, b) {
      final sa = start(a), sb = start(b);
      if (sa != null && sb != null && sa != sb) return sa.compareTo(sb);
      if ((sa == null) != (sb == null)) return sa == null ? 1 : -1;
      return id(a).compareTo(id(b));
    });
  return {for (var i = 0; i < sorted.length; i++) id(sorted[i]): i + 1};
}
