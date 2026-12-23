// How a visit frequency is written: discipline, then visits per week × weeks
// ("SN 2W4, 1W4"). Pure rules (no widgets, no API), tested on the VM.

/// The Plan of Care's disciplines (client meeting, Dec 18, 2026), in the order
/// they are listed, each with the staff that share its one frequency. The
/// supervisor's codes come before the assistant's.
const planOfCareStaff = <String, List<String>>{
  'SN': ['SN', 'RN', 'LVN', 'LPN'],
  'PT': ['PT', 'PTA'],
  'OT': ['OT', 'COTA', 'OTA'],
  'ST': ['ST', 'SLP'],
  'MSW': ['MSW'],
  'HHA': ['HHA'],
  'RD': ['RD', 'RDN'],
};

String _plainCode(String code) =>
    code.replaceAll(RegExp(r'<[^>]+>'), '').trim();

/// Whether [code] is on the Plan of Care's list; AUD, BC, DME... are not.
bool isPlanOfCareDiscipline(String code) => planOfCareStaff.values
    .any((s) => s.contains(_plainCode(code).toUpperCase()));

/// The discipline a frequency is written under: RN and LVN share SN's, PTA
/// PT's, COTA OT's. A code not on the list stays as it is.
String frequencyDiscipline(String code) {
  final c = _plainCode(code);
  for (final MapEntry(key: discipline, value: staff)
      in planOfCareStaff.entries) {
    if (staff.contains(c.toUpperCase())) return discipline;
  }
  return c;
}

/// Who does the first and the last visit of a frequency an assistant shares;
/// null when the discipline has no assistant.
String? frequencySupervisor(String discipline) =>
    const {'SN': 'RN', 'PT': 'PT', 'OT': 'OT'}[discipline];

/// The visits of a frequency that are the supervisor's: the first and the
/// last, and, when the frequency runs past 30 days, the 30-day visit (the
/// one nearest day 30 counted from the first; the earlier on a tie). Most
/// frequencies are 30 days, so their last visit is the 30-day one.
Set<DateTime> supervisorVisitDays(Iterable<DateTime> visits) {
  final days = {for (final v in visits) DateTime(v.year, v.month, v.day)}
      .toList()
    ..sort();
  if (days.isEmpty) return {};
  final first = days.first, last = days.last;
  final marked = {first, last};
  int dayNo(DateTime d) => DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(first.year, first.month, first.day))
      .inDays;
  if (days.length > 2 && dayNo(last) >= 30) {
    DateTime? best;
    for (final d in days.skip(1).take(days.length - 2)) {
      if (best == null || (dayNo(d) - 29).abs() < (dayNo(best) - 29).abs()) {
        best = d;
      }
    }
    if (best != null) marked.add(best);
  }
  return marked;
}

/// [visits] as visits per week × weeks, in date order. Weeks run Sunday to
/// Saturday like the calendar. Weeks in a row with the same number of visits
/// join: Dec 1, 2, 9, 11, 16, 23, 30 → "2W2, 1W3".
String frequencySummary(Iterable<DateTime> visits) {
  final days = {for (final v in visits) DateTime(v.year, v.month, v.day)}
      .toList()
    ..sort();
  final perWeek = <DateTime, int>{};
  for (final d in days) {
    final sunday = DateTime(d.year, d.month, d.day - d.weekday % 7);
    perWeek[sunday] = (perWeek[sunday] ?? 0) + 1;
  }
  final runs = <({int visits, int weeks})>[];
  DateTime? next; // the Sunday that would continue the last run
  for (final MapEntry(key: sunday, value: count) in perWeek.entries) {
    if (runs.isNotEmpty && runs.last.visits == count && sunday == next) {
      runs.last = (visits: count, weeks: runs.last.weeks + 1);
    } else {
      runs.add((visits: count, weeks: 1));
    }
    next = DateTime(sunday.year, sunday.month, sunday.day + 7);
  }
  return runs.map((r) => '${r.visits}W${r.weeks}').join(', ');
}

/// A frequency text with its discipline in front and a capital W:
/// ("PT", "2w2, 1w3") → "PT 2W2, 1W3". The numbers are left as they are;
/// '' stays ''.
String frequencyWithDiscipline(String discipline, String text) {
  final t = text.trim().replaceAllMapped(
      RegExp(r'\b(\d+)\s*w\s*(\d+)\b', caseSensitive: false),
      (m) => '${m[1]}W${m[2]}');
  final d = frequencyDiscipline(discipline);
  if (t.isEmpty || d.isEmpty) return t;
  return t.toUpperCase().startsWith('${d.toUpperCase()} ') ? t : '$d $t';
}
