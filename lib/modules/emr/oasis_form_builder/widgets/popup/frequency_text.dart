// How a visit frequency is written: discipline, then visits per week × weeks
// ("SN 2W4, 1W4"). Pure rules (no widgets, no API), tested on the VM.

import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master.dart';

/// The Plan of Care's disciplines (client meeting, Dec 18, 2026), in the order
/// they are listed.
const kPlanOfCareDisciplines = ['SN', 'PT', 'OT', 'ST', 'MSW', 'HHA', 'RD'];

ClinicianMaster? _staffOf;
Map<String, List<String>> _staff = const {};

/// Each Plan of Care discipline with the staff that share its one frequency,
/// from the Clinician Type Master: its members (RN and LVN for SN, PT and PTA
/// for PT) and their old names (LPN, OTA, SLP, RDN). The supervisor's codes
/// come before the assistant's: SN → SN, RN, LVN, LPN.
Map<String, List<String>> get planOfCareStaff {
  final m = ClinicianMaster.current;
  if (!identical(m, _staffOf)) {
    _staff = planOfCareStaffOf(m);
    _staffOf = m;
  }
  return _staff;
}

Map<String, List<String>> planOfCareStaffOf(ClinicianMaster master) {
  final members = [
    ...master.all.where((r) => !r.requiresSupervisor),
    ...master.all.where((r) => r.requiresSupervisor),
  ];
  return {
    for (final d in kPlanOfCareDisciplines)
      d: {
        d,
        for (final r in members)
          if (r.parentDiscipline == d) ...[
            r.code,
            for (final MapEntry(key: alias, value: code)
                in kClinicianCodeAliases.entries)
              if (code == r.code) alias,
          ],
      }.toList(),
  };
}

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
String? frequencySupervisor(String discipline, [ClinicianMaster? master]) {
  final m = master ?? ClinicianMaster.current;
  final lead = m.leadOfFamily(discipline);
  return lead != null && m.assistantsOf(lead).isNotEmpty ? lead : null;
}

/// The visits of a frequency that stay the supervisor's when an assistant
/// follows up (client call Dec 21, 2026, 3.2.3): the last visit and, when the
/// frequency runs past day 30, the 30-day visit (the one nearest day 30; the
/// earlier on a tie). Days count from [episodeStart] (day 1), else from the
/// first visit. The first visit after the evaluation may be the assistant's:
/// the evaluation was the supervisor's. Same rule as the server's
/// supervisorVisitIndexes.
Set<DateTime> supervisorVisitDays(Iterable<DateTime> visits,
    {DateTime? episodeStart}) {
  final days = {for (final v in visits) DateTime(v.year, v.month, v.day)}
      .toList()
    ..sort();
  if (days.isEmpty) return {};
  final from = episodeStart ?? days.first;
  final last = days.last;
  final marked = {last};
  int dayNo(DateTime d) => DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(from.year, from.month, from.day))
      .inDays;
  if (dayNo(last) > 29) {
    DateTime? best;
    for (final d in days.take(days.length - 1)) {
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
