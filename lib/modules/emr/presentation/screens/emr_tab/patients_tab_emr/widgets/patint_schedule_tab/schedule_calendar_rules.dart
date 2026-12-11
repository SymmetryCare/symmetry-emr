import 'package:flutter/material.dart';

/// Patient Schedule calendar rules, as in the ProHealth design.

/// The short name of a visit type on the calendar ("OT Revisit", not
/// "Occupational Therapy Visit Note"): SOC, ROC, Recert, Eval, Re-eval,
/// Discipline DC, DC OASIS, Supervisory, Missed Visit, else Revisit.
String scheduleVisitShortName(String? typeOfVisit, {bool missed = false}) {
  final t = (typeOfVisit ?? '').trim().toLowerCase();
  if (missed || t.contains('missed')) return 'Missed Visit';
  if (t.contains('oasis') && t.contains('discharge')) return 'DC OASIS';
  if (t.contains('discharge')) return 'Discipline DC';
  if (t.contains('start of care') || t == 'soc') return 'SOC';
  if (t.contains('resumption') || t == 'roc') return 'ROC';
  if (t.contains('recert')) return 'Recert';
  if (t.contains('reassess') || t.contains('re-assess') || t.contains('re-eval') || t.contains('reeval')) {
    return 'Re-eval';
  }
  if (t.contains('eval')) return 'Eval';
  if (t.contains('supervis')) return 'Supervisory';
  if (t.contains('transfer')) return 'Transfer';
  if (t.contains('care coordination')) return 'Care Coordination';
  if (t.contains('prn')) return 'PRN';
  return 'Revisit';
}

/// "PT SOC", "PTA Missed Visit": the discipline and the short visit name.
String scheduleVisitLabel(String? abbreviation, String? typeOfVisit, String? status) {
  final short = scheduleVisitShortName(typeOfVisit, missed: (status ?? '').toLowerCase() == 'missed');
  return '${(abbreviation ?? '').trim()} $short'.trim();
}

/// The first day shown: the Sunday of the week the episode starts in
/// (weeks run Sunday to Saturday, as in the design).
DateTime scheduleGridStart(DateTime from) =>
    DateTime(from.year, from.month, from.day - from.weekday % 7);

/// The last day shown: the Saturday of the week the episode ends in.
DateTime scheduleGridEnd(DateTime to) =>
    DateTime(to.year, to.month, to.day + (6 - to.weekday % 7));

/// Days in the SOC's eval window: the SOC day (day 0) to day 5.
const scheduleEvalWindowDays = 6;

/// Days in the recert window at the end of the episode.
const scheduleRecertWindowDays = 5;

/// The calendar zones.
enum ScheduleZone { evalWindow, first30, second30, recertWindow, outside }

/// Which zone a day is in, for an episode [from] – [to] whose second 30
/// days start on [mid].
ScheduleZone scheduleZoneOf(DateTime date, DateTime from, DateTime mid, DateTime to) {
  final d = DateUtils.dateOnly(date);
  final f = DateUtils.dateOnly(from);
  final t = DateUtils.dateOnly(to);
  if (d.isBefore(f) || d.isAfter(t)) return ScheduleZone.outside;
  final recertStart = DateTime(t.year, t.month, t.day - (scheduleRecertWindowDays - 1));
  if (!d.isBefore(recertStart)) return ScheduleZone.recertWindow;
  if (!d.isBefore(DateUtils.dateOnly(mid))) return ScheduleZone.second30;
  final evalEnd = DateTime(f.year, f.month, f.day + scheduleEvalWindowDays);
  return d.isBefore(evalEnd) ? ScheduleZone.evalWindow : ScheduleZone.first30;
}

/// The colour of each zone, as in the design.
const scheduleZoneColors = <ScheduleZone, Color>{
  ScheduleZone.evalWindow: Color(0xFFE7F3E7),
  ScheduleZone.first30: Color(0xFFFFF3F2),
  ScheduleZone.second30: Color(0xFFFFF6E6),
  ScheduleZone.recertWindow: Color(0xFFF9EDFF),
  ScheduleZone.outside: Colors.white,
};
