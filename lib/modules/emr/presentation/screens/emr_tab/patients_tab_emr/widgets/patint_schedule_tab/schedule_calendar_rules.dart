import 'package:flutter/material.dart';

/// Patient Schedule calendar rules, as in the ProHealth design.

/// The short name of a visit type on the calendar ("OT Revisit", not
/// "Occupational Therapy Visit Note"): SOC, ROC, ROC/Recert (the combined form
/// of a ROC inside the recert window), Recert, Eval, Re-eval,
/// Discipline DC, DC OASIS, Supervisory, Missed Visit, else Revisit.
String scheduleVisitShortName(String? typeOfVisit, {bool missed = false}) {
  final t = (typeOfVisit ?? '').trim().toLowerCase();
  if (missed || t.contains('missed')) return 'Missed Visit';
  if (t.contains('oasis') && t.contains('discharge')) return 'DC OASIS';
  if (t.contains('discharge')) return 'Discipline DC';
  if (t.contains('start of care') || t == 'soc') return 'SOC';
  if (t.contains('recert') && RegExp(r'\broc\b|resumption').hasMatch(t)) {
    return 'ROC/Recert';
  }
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

/// The design's colours by discipline abbreviation (also in Manage Frequency);
/// any other discipline has the colour the server gives it.
const scheduleDisciplineColors = <String, Color>{
  'PT': Color(0xFFF33A94),
  'PTA': Color(0xFFF33A94),
  'OT': Color(0xFFF58817),
  'ST': Color(0xFF3C78BA),
};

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

/// Days of each zone, counted from the episode start, as the agency wants
/// them (the SOC day is day 1): the eval window 6 (days 1–6, the SOC day and
/// the 5 after it), the rest of the 1st 30 days 24 (days 7–30), the 2nd 30
/// days 25 (days 31–55) and the recert window 5 (days 56–60, the last 5 days;
/// the backend's recertWindow is the same days). Client call 23 Dec, 5.1.
const scheduleEvalWindowDays = 6;
const scheduleFirst30Days = 24;
const scheduleSecond30Days = 25;
const scheduleRecertWindowDays = 5;

/// The calendar zones. [afterRecert]: episode days past the recert window
/// (none in a 60-day episode), shown in no zone colour.
enum ScheduleZone { evalWindow, first30, second30, recertWindow, afterRecert, outside }

/// Days from the episode start to the first day of [zone].
int _zoneOffset(ScheduleZone zone) => switch (zone) {
      ScheduleZone.evalWindow => 0,
      ScheduleZone.first30 => scheduleEvalWindowDays,
      ScheduleZone.second30 => scheduleEvalWindowDays + scheduleFirst30Days,
      ScheduleZone.recertWindow => scheduleEvalWindowDays + scheduleFirst30Days + scheduleSecond30Days,
      _ => scheduleEvalWindowDays + scheduleFirst30Days + scheduleSecond30Days + scheduleRecertWindowDays,
    };

/// "Start of 2nd 30 days": episode day 31, where the 2nd 30-day billing
/// period and its colour start (as on the New Discipline calendar).
DateTime scheduleSecondPeriodStart(DateTime from) =>
    scheduleZoneStart(from, ScheduleZone.second30);

/// The first day of [zone] in an episode that starts on [from].
DateTime scheduleZoneStart(DateTime from, ScheduleZone zone) =>
    DateTime(from.year, from.month, from.day + _zoneOffset(zone));

/// Which zone a day is in, for an episode [from] – [to].
ScheduleZone scheduleZoneOf(DateTime date, DateTime from, DateTime to) {
  final d = DateUtils.dateOnly(date);
  final f = DateUtils.dateOnly(from);
  if (d.isBefore(f) || d.isAfter(DateUtils.dateOnly(to))) return ScheduleZone.outside;
  for (final zone in [ScheduleZone.first30, ScheduleZone.second30, ScheduleZone.recertWindow, ScheduleZone.afterRecert]) {
    if (d.isBefore(scheduleZoneStart(f, zone))) return ScheduleZone.values[zone.index - 1];
  }
  return ScheduleZone.afterRecert;
}

/// The colour of each zone, as in the design.
const scheduleZoneColors = <ScheduleZone, Color>{
  ScheduleZone.evalWindow: Color(0xFFE7F3E7),
  ScheduleZone.first30: Color(0xFFFFF3F2),
  ScheduleZone.second30: Color(0xFFFFF6E6),
  ScheduleZone.recertWindow: Color(0xFFF9EDFF),
  ScheduleZone.afterRecert: Colors.white,
  ScheduleZone.outside: Colors.white,
};
