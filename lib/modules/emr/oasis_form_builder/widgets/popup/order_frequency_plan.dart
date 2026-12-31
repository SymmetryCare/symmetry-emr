// Physician Order → Edit Frequencies (task list 1.9): the plan the order
// carries, as readable text the server reads on Submit
// (order-frequency.rules.ts): "SN 1W6: 01/04/2027, 01/11/2027; PT: no visits".
// Pure rules, no widgets, no API.

import 'package:intl/intl.dart';

import 'frequency_calendar_plan.dart';
import 'frequency_text.dart';

final _us = DateFormat('MM/dd/yyyy');
const orderFrequencyDisciplines = {'SN', 'PT', 'OT', 'ST', 'HHA', 'MSW'};

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Each discipline's open days from [today] on: the plan before any change.
Map<String, List<DateTime>> currentFrequencyPlan(
    Iterable<PatientDayVisit> visits, DateTime today) {
  final from = _day(today);
  final plan = <String, Set<DateTime>>{};
  for (final v in visits) {
    if (v.completed || v.missed || v.day.isBefore(from)) continue;
    plan.putIfAbsent(v.discipline, () => {}).add(_day(v.day));
  }
  return {
    for (final e in plan.entries) e.key: e.value.toList()..sort(),
  };
}

/// The plans written in an order's detail; {} when it holds none (e.g.
/// "Visit scheduled for 12/22/2026").
Map<String, List<DateTime>> parseOrderFrequencyDetail(String detail) {
  final plans = <String, List<DateTime>>{};
  for (final segment in detail.split(';')) {
    final m = RegExp(r'^([A-Za-z]+)\b[^:]*:\s*(.*)$').firstMatch(segment.trim());
    if (m == null) continue;
    final discipline = m.group(1)!.toUpperCase();
    if (!orderFrequencyDisciplines.contains(discipline)) {
      continue;
    }
    final rest = m.group(2)!;
    final days = <DateTime>{
      for (final d in RegExp(r'\b(\d{1,2})/(\d{1,2})/(\d{4})\b').allMatches(rest))
        DateTime(int.parse(d.group(3)!), int.parse(d.group(1)!),
            int.parse(d.group(2)!)),
    }.toList()
      ..sort();
    if (days.isEmpty && !RegExp('no visits', caseSensitive: false).hasMatch(rest)) {
      continue;
    }
    plans[discipline] = days;
  }
  return plans;
}

/// The order's detail for the disciplines whose days differ from [before];
/// '' when nothing changed.
String orderFrequencyDetail(
    Map<String, List<DateTime>> after, Map<String, List<DateTime>> before) {
  String key(List<DateTime> days) =>
      (days.map(_day).toSet().toList()..sort()).map(_us.format).join(',');
  final parts = <String>[];
  for (final discipline in {...before.keys, ...after.keys}) {
    final days = (after[discipline] ?? const <DateTime>[]).map(_day).toSet().toList()
      ..sort();
    if (key(days) == key(before[discipline] ?? const [])) continue;
    parts.add(days.isEmpty
        ? '$discipline: no visits'
        : '${frequencyWithDiscipline(discipline, frequencySummary(days))}: '
            '${days.map(_us.format).join(', ')}');
  }
  return parts.join('; ');
}
