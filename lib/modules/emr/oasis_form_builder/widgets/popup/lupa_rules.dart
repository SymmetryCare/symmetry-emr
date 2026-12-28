// LUPA (task 2.6): Medicare pays each 30-day period of the episode in full
// only from a minimum number of visits, all disciplines together. The
// backend sends that threshold per period (GET /patient-visits/lupa/...), or
// none when Medicare is not primary or the OASIS is not finished: then
// nothing is shown and nobody is warned. A warning, never a hard stop.
// Pure rules (no widgets, no API), tested on the VM.

import 'frequency_calendar_plan.dart';
import 'order_frequency_plan.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// An episode and the visits each of its 30-day periods needs.
class LupaEpisode {
  const LupaEpisode({
    required this.start,
    this.end,
    this.first30Threshold,
    this.second30Threshold,
  });

  final DateTime start;
  final DateTime? end;

  /// Null: no threshold for the period.
  final int? first30Threshold;
  final int? second30Threshold;

  /// The visits [period] (1 or 2) needs; null when there is no threshold.
  int? threshold(int period) {
    final t = switch (period) {
      1 => first30Threshold,
      2 => second30Threshold,
      _ => null,
    };
    return t == null || t <= 0 ? null : t;
  }

  bool get hasThreshold => threshold(1) != null || threshold(2) != null;

  /// The last day of [period].
  DateTime lastDay(int period) => period == 1
      ? DateTime(start.year, start.month, start.day + 29)
      : _day(end ?? DateTime(start.year, start.month, start.day + 59));
}

/// A 30-day period with fewer visits planned than it needs.
class LupaRisk {
  const LupaRisk(this.period, this.planned, this.threshold);

  /// 1 or 2.
  final int period;

  /// Visits done or still to be done (missed ones do not count).
  final int planned;
  final int threshold;

  /// "2nd 30 days: 1 of 3 visits".
  String get text =>
      '${period == 1 ? '1st' : '2nd'} 30 days: $planned of $threshold visits';
}

/// Whether [planned] visits make a period that needs [threshold] a LUPA. A
/// period with no visit at all is not billed, so it is none.
bool isLupa(int planned, int? threshold) =>
    threshold != null && planned > 0 && planned < threshold;

/// The periods of [episode] that [visitDays] (one entry per visit, missed
/// ones left out) make a LUPA. A period over before [today] is left out:
/// nothing planned now changes it.
List<LupaRisk> lupaRisks(
  LupaEpisode? episode,
  Iterable<DateTime> visitDays, {
  required DateTime today,
}) {
  if (episode == null || !episode.hasThreshold) return const [];
  final planned = {1: 0, 2: 0};
  for (final d in visitDays) {
    final period = episodePeriod(d, episode.start, episode.end);
    if (period > 0) planned[period] = planned[period]! + 1;
  }
  return [
    for (final period in const [1, 2])
      if (!episode.lastDay(period).isBefore(_day(today)) &&
          isLupa(planned[period]!, episode.threshold(period)))
        LupaRisk(period, planned[period]!, episode.threshold(period)!),
  ];
}

/// The days of the patient's visits once [picked] (by discipline) is
/// ordered: what is on the schedule and the picked days, a day in both once.
/// [replacesOpen]: the plan replaces the disciplines' open visits from
/// [today] on (a Physician Order's Edit Frequencies), so an open visit whose
/// day was taken off no longer counts.
List<DateTime> plannedVisitDays(
  Iterable<PatientDayVisit> scheduled,
  Map<String, Iterable<DateTime>> picked, {
  bool replacesOpen = false,
  required DateTime today,
}) {
  final open = replacesOpen
      ? currentFrequencyPlan(scheduled, today)
      : const <String, List<DateTime>>{};
  final kept = [
    for (final v in scheduled)
      if (!v.missed &&
          !(!v.completed &&
              picked.containsKey(v.discipline) &&
              (open[v.discipline]?.contains(_day(v.day)) ?? false)))
        v,
  ];
  final taken = {for (final v in kept) (v.discipline, _day(v.day))};
  return [
    for (final v in kept) _day(v.day),
    for (final e in picked.entries)
      for (final d in e.value.map(_day).toSet())
        if (!taken.contains((e.key, d))) d,
  ];
}
