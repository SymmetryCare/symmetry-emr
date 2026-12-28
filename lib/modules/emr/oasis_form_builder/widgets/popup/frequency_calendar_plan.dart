// Manage Frequency's calendar: the episode's days, the patient's visits and
// who may plot what (client meeting Dec 18, 2026, sections 7.3 and 7.4).
// Pure rules (no widgets, no API), tested on the VM.

import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master.dart';

import 'frequency_text.dart';
import 'lupa_rules.dart';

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
    this.lupa,
    this.nextEpisode = false,
    this.earlierVisits = const [],
  });

  static const none = FrequencyCalendarSetup();

  /// The episode in effect, or on a recert form the one after it
  /// ([nextEpisode]); null when the patient has none yet (a SOC evaluation
  /// before it is completed).
  final DateTime? episodeStart;
  final DateTime? episodeEnd;

  /// The patient's visits in the episode, every discipline.
  final List<PatientDayVisit> visits;

  /// The form clinician's employee type (RN, PT, LVN...); '' when unknown.
  final String clinicianCode;

  /// The episode's LUPA thresholds; null when there are none to warn about.
  final LupaEpisode? lupa;

  /// The form is a recert: the episode is the one it starts, and only its days
  /// can be picked.
  final bool nextEpisode;

  /// With [nextEpisode]: the patient's visits in the episode before it. They
  /// say which disciplines are on the case, and are not counted.
  final List<PatientDayVisit> earlierVisits;
}

/// The recert forms: ROC/Recert (RN, PT, OT, ST) and Recert (the same). The
/// visits plotted on them are the next episode's.
const Set<int> recertFormIds = {10, 11, 12, 13, 47, 48, 49, 50};

/// The Manage Frequency questions of [recertFormIds].
const Set<int> recertFrequencyQuestions = {
  100313008, 110348008, 120383008, 130416008, // ROC / Recert
  470773008, 480808008, 490843008, 500876008, // Recert
};

/// Whether [day] is one of the days from [start] to [end].
bool dayWithin(DateTime day, DateTime start, DateTime end) =>
    !_day(day).isBefore(_day(start)) && !_day(day).isAfter(_day(end));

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

/// The Plan of Care's own discipline on each Evaluation, ROC/Recert and
/// Recert form's Manage Frequency question.
const Map<int, String> frequencyQuestionDiscipline = {
  300547007: 'SN', 310564008: 'PT', 320581009: 'OT', 330594009: 'ST', // Evaluations
  100313008: 'SN', 110348008: 'PT', 120383008: 'OT', 130416008: 'ST', // ROC / Recert
  470773008: 'SN', 480808008: 'PT', 490843008: 'OT', 500876008: 'ST', // Recert
};

/// Whether [days] picked for [discipline] on Manage Frequency question
/// [questionId] can be saved (task list 1.5). A frequency needs two or more
/// visits; one day for another discipline is its evaluation (an RN plots one
/// PT evaluation), which the server sends to the Scheduler. HHA is always a
/// frequency. None picked is fine.
bool frequencyDaysValid(int questionId, String discipline, int days) {
  if (days == 0 || days >= 2) return true;
  final own = frequencyQuestionDiscipline[questionId];
  final d = frequencyDiscipline(discipline);
  return own != null && d != own && d != 'HHA';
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

/// Whether the discipline's lead may plot an aide's frequency: it supervises
/// aides (RN, PT, OT, ST; Clinician Type Master).
bool _plotsForAides(String discipline, ClinicianMaster m) {
  final lead = m.leadOfFamily(discipline);
  return lead != null && m.supervises(lead, 'HHA');
}

/// What a clinician of [clinicianCode] may plot for [discipline] (7.4.1-7.4.3):
/// - their own discipline: a frequency (SN only by the RN, PT by the PT, OT
///   by the OT; an assistant plots none);
/// - HHA: a frequency, for RN, PT, OT and ST;
/// - another discipline: one evaluation visit, by an RN only, and only while
///   the patient has no visit of it ([ordered] false).
/// An unknown clinician (not on the Plan of Care list) keeps every choice.
PlotRule plotRule(String clinicianCode, String discipline,
    {bool ordered = false, ClinicianMaster? master}) {
  final m = master ?? ClinicianMaster.current;
  final code = clinicianCode.replaceAll(RegExp(r'<[^>]+>'), '').trim().toUpperCase();
  if (code.isEmpty || !isPlanOfCareDiscipline(code)) return PlotRule.frequency;
  if (m.isAssistant(code)) return PlotRule.none;
  final own = frequencyDiscipline(code);
  final target = frequencyDiscipline(discipline);
  if (target == own) return PlotRule.frequency;
  if (target == 'HHA' && _plotsForAides(own, m)) return PlotRule.frequency;
  if (own == 'SN' && !ordered) return PlotRule.oneEvaluation;
  return PlotRule.none;
}

/// Why [rule] limits the clinician on [discipline]; '' for a frequency.
String plotRuleNote(PlotRule rule, String clinicianCode, String discipline,
    {bool ordered = false, ClinicianMaster? master}) {
  final m = master ?? ClinicianMaster.current;
  final d = frequencyDiscipline(discipline);
  final code = clinicianCode.replaceAll(RegExp(r'<[^>]+>'), '').trim().toUpperCase();
  switch (rule) {
    case PlotRule.frequency:
      return '';
    case PlotRule.oneEvaluation:
      return 'One $d evaluation visit only: it tells the office the patient needs $d.';
    case PlotRule.none:
      if (m.isAssistant(code)) {
        final sup = frequencySupervisor(frequencyDiscipline(code), m) ?? '';
        return sup.isEmpty
            ? 'Only the supervising clinician plots visits.'
            : 'Only the $sup plots visits.';
      }
      if (ordered && frequencyDiscipline(code) == 'SN') {
        return '$d is already ordered for this patient; its clinician plots its visits.';
      }
      final own = frequencyDiscipline(code);
      final hha = _plotsForAides(own, m) ? ' and HHA' : '';
      return 'You plot visits for $own$hha only.';
  }
}

/// The assistant a ticked discipline may ask to follow (7.4.5): its
/// assistant (Clinician Type Master): the LVN for SN, whoever completes the
/// form; for the others (PTA for PT, COTA for OT) only when its own lead
/// completes it. Null for disciplines with no assistant.
String? followRequestFor(String discipline, String clinicianCode,
    [ClinicianMaster? master]) {
  final m = master ?? ClinicianMaster.current;
  final code = ClinicianMaster.codeOf(clinicianCode);
  final target = frequencyDiscipline(discipline);
  final lead = m.leadOfFamily(target);
  if (lead == null) return null;
  final assistants = m.assistantsOf(lead);
  if (assistants.isEmpty) return null;
  return target == 'SN' || code == lead ? assistants.first : null;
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
