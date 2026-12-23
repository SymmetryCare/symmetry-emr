// Manage Frequency's calendar: the episode's days, the patient's visits and
// who may plot what (client meeting Dec 18, 2026, sections 7.3 and 7.4).
// Pure rules (no widgets, no API), tested on the VM.

import 'frequency_text.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// One visit on the patient's schedule. The day and discipline drive the
/// rules (busy days, visit numbers, frequency); the rest is shown on the
/// calendar like the patient's Schedule tab: "OT Revisit" and who does it.
class PatientDayVisit {
  const PatientDayVisit(
    this.day,
    this.discipline, {
    this.code = '',
    this.label = '',
    this.clinician = '',
    this.start,
    this.completed = false,
    this.missed = false,
  });

  /// Day only.
  final DateTime day;

  /// SN, PT, HHA... (RN and LVN are SN).
  final String discipline;

  /// The clinician's own discipline as the server names it (RN, LVN, PTA
  /// ...), for its colour; '' when not known.
  final String code;

  /// The Schedule tab's short label: "PTA Revisit", "RN Missed Visit".
  final String label;

  /// Who does the visit ("Ryan Mendoza"); '' when not known.
  final String clinician;

  /// When it starts, to list a day's visits in order.
  final DateTime? start;

  final bool completed;
  final bool missed;
}

/// Each day's visits in [visits] (any discipline, '' too), earliest first.
Map<DateTime, List<PatientDayVisit>> visitsByDay(
    Iterable<PatientDayVisit> visits) {
  final byDay = <DateTime, List<PatientDayVisit>>{};
  for (final v in visits) {
    byDay.putIfAbsent(_day(v.day), () => []).add(v);
  }
  for (final list in byDay.values) {
    list.sort((a, b) => (a.start ?? a.day).compareTo(b.start ?? b.day));
  }
  return byDay;
}

/// What the calendar knows about the form's patient. [none] when the form is
/// not saved yet or the patient could not be loaded: the calendar then works
/// as before (from this month, anyone plots anything).
class FrequencyCalendarSetup {
  const FrequencyCalendarSetup({
    this.episodeStart,
    this.episodeEnd,
    this.visits = const [],
    this.clinicianCode = '',
  });

  static const none = FrequencyCalendarSetup();

  /// The episode in effect; null when the patient has none yet (a SOC
  /// evaluation before it is completed).
  final DateTime? episodeStart;
  final DateTime? episodeEnd;

  /// The patient's visits in the episode, every discipline.
  final List<PatientDayVisit> visits;

  /// The form clinician's employee type (RN, PT, LVN...); '' when unknown.
  final String clinicianCode;
}

/// The calendar's days, whole weeks from Sunday. With an episode: from the
/// Sunday on or before its first day to the Saturday on or after its last
/// (60 days when the end is not known). Without one: from the Sunday on or
/// before the 1st of [today]'s month, at least 70 days and to the end of next
/// month.
List<DateTime> frequencyCalendarDays(DateTime today,
    {DateTime? episodeStart, DateTime? episodeEnd}) {
  if (episodeStart != null) {
    final start = _day(episodeStart);
    var end = _day(episodeEnd ?? start.add(const Duration(days: 59)));
    if (end.isBefore(start)) end = DateTime(start.year, start.month, start.day + 59);
    final first = DateTime(start.year, start.month, start.day - start.weekday % 7);
    final last = DateTime(end.year, end.month, end.day + (6 - end.weekday % 7));
    return [
      for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) d,
    ];
  }
  final firstOfMonth = DateTime(today.year, today.month, 1);
  final first = DateTime(firstOfMonth.year, firstOfMonth.month,
      firstOfMonth.day - firstOfMonth.weekday % 7);
  final endOfNextMonth = DateTime(today.year, today.month + 2, 0);
  final days = <DateTime>[];
  for (var d = first;
      !d.isAfter(endOfNextMonth) || days.length < 70;
      d = DateTime(d.year, d.month, d.day + 1)) {
    days.add(d);
  }
  return days;
}

/// Which 30 days of the episode [day] is in: 1 (days 1-30), 2 (days 31-60),
/// 0 outside the episode or when there is none.
int episodePeriod(DateTime day, DateTime? episodeStart, [DateTime? episodeEnd]) {
  if (episodeStart == null) return 0;
  final d = _day(day);
  final start = _day(episodeStart);
  if (d.isBefore(start)) return 0;
  if (episodeEnd != null && d.isAfter(_day(episodeEnd))) return 0;
  final n = DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(start.year, start.month, start.day))
      .inDays;
  return n < 30 ? 1 : (n < 60 ? 2 : 0);
}

/// [discipline]'s frequency on the Disciplines list: the patient's visits
/// already scheduled and the days picked on this form, together (a day in
/// both counts once). SN visits on Dec 23 and 26 → "2W1"; '' when none.
String disciplineFrequency(String discipline,
        Iterable<PatientDayVisit> scheduled, Iterable<DateTime> picked) =>
    frequencySummary([
      for (final v in scheduled)
        if (v.discipline == discipline) v.day,
      ...picked,
    ]);

/// The disciplines with a visit on each day, in the Plan of Care's order
/// (SN, PT, OT...), each once.
Map<DateTime, List<String>> disciplinesByDay(Iterable<PatientDayVisit> visits) {
  final order = planOfCareStaff.keys.toList();
  int rank(String d) {
    final i = order.indexOf(d);
    return i < 0 ? order.length : i;
  }

  final byDay = <DateTime, Set<String>>{};
  for (final v in visits) {
    if (v.discipline.isEmpty) continue;
    byDay.putIfAbsent(_day(v.day), () => {}).add(v.discipline);
  }
  return {
    for (final e in byDay.entries)
      e.key: e.value.toList()..sort((a, b) => rank(a).compareTo(rank(b))),
  };
}

/// The number of the visit picked on [day]: it follows the patient's
/// [discipline] visits up to that day (after 6 visits the next is 7), then
/// the days picked before it.
int plannedVisitNumber(DateTime day, List<DateTime> picked,
    Iterable<PatientDayVisit> visits, String discipline) {
  final d = _day(day);
  final before = visits
      .where((v) => v.discipline == discipline && !_day(v.day).isAfter(d))
      .length;
  final earlierPicks = picked.map(_day).toSet().where((p) => p.isBefore(d)).length;
  return before + earlierPicks + 1;
}

/// How a clinician may plot a discipline's visits on Manage Frequency.
enum PlotRule {
  /// Any number of visits: their own discipline, or HHA.
  frequency,

  /// One evaluation visit: an RN telling the office the patient needs that
  /// discipline.
  oneEvaluation,

  /// None.
  none,
}

const _assistants = {'LVN', 'LPN', 'PTA', 'COTA', 'OTA'};
const _hhaPlotters = {'SN', 'PT', 'OT', 'ST'};

/// What a clinician of [clinicianCode] may plot for [discipline] (7.4.1-7.4.3):
/// - their own discipline: a frequency (SN only by the RN, PT by the PT, OT
///   by the OT; an assistant plots none);
/// - HHA: a frequency, for RN, PT, OT and ST;
/// - another discipline: one evaluation visit, by an RN only, and only while
///   the patient has no visit of it ([ordered] false).
/// An unknown clinician (not on the Plan of Care list) keeps every choice.
PlotRule plotRule(String clinicianCode, String discipline, {bool ordered = false}) {
  final code = clinicianCode.replaceAll(RegExp(r'<[^>]+>'), '').trim().toUpperCase();
  if (code.isEmpty || !isPlanOfCareDiscipline(code)) return PlotRule.frequency;
  if (_assistants.contains(code)) return PlotRule.none;
  final own = frequencyDiscipline(code);
  final target = frequencyDiscipline(discipline);
  if (target == own) return PlotRule.frequency;
  if (target == 'HHA' && _hhaPlotters.contains(own)) return PlotRule.frequency;
  if (own == 'SN' && !ordered) return PlotRule.oneEvaluation;
  return PlotRule.none;
}

/// Why [rule] limits the clinician on [discipline]; '' for a frequency.
String plotRuleNote(PlotRule rule, String clinicianCode, String discipline,
    {bool ordered = false}) {
  final d = frequencyDiscipline(discipline);
  final code = clinicianCode.replaceAll(RegExp(r'<[^>]+>'), '').trim().toUpperCase();
  switch (rule) {
    case PlotRule.frequency:
      return '';
    case PlotRule.oneEvaluation:
      return 'One $d evaluation visit only: it tells the office the patient needs $d.';
    case PlotRule.none:
      if (_assistants.contains(code)) {
        final sup = frequencySupervisor(frequencyDiscipline(code)) ?? '';
        return sup.isEmpty
            ? 'Only the supervising clinician plots visits.'
            : 'Only the $sup plots visits.';
      }
      if (ordered && frequencyDiscipline(code) == 'SN') {
        return '$d is already ordered for this patient; its clinician plots its visits.';
      }
      final own = frequencyDiscipline(code);
      final hha = _hhaPlotters.contains(own) ? ' and HHA' : '';
      return 'You plot visits for $own$hha only.';
  }
}

/// The assistant a ticked discipline may ask to follow (7.4.5): the LVN for
/// SN; the PTA for PT and the COTA for OT, only when a PT (OT) completes the
/// form. Null for the others.
String? followRequestFor(String discipline, String clinicianCode) {
  final code = clinicianCode.replaceAll(RegExp(r'<[^>]+>'), '').trim().toUpperCase();
  switch (frequencyDiscipline(discipline)) {
    case 'SN':
      return 'LVN';
    case 'PT':
      return code == 'PT' ? 'PTA' : null;
    case 'OT':
      return code == 'OT' ? 'COTA' : null;
    default:
      return null;
  }
}

/// [picked] after a click on [day] under [rule]: a frequency adds or removes
/// the day; one evaluation keeps only that day (or none when it was the one
/// picked); none changes nothing.
List<DateTime> plotClick(PlotRule rule, List<DateTime> picked, DateTime day) {
  final d = _day(day);
  final days = picked.map(_day).toSet().toList()..sort();
  switch (rule) {
    case PlotRule.none:
      return days;
    case PlotRule.oneEvaluation:
      return days.length == 1 && days.single == d ? [] : [d];
    case PlotRule.frequency:
      if (!days.remove(d)) days.add(d);
      return days..sort();
  }
}
