// Physician Order → Order Type → "Add a New Discipline": the data behind the
// Add popup and the episode calendar. Static for now (no widgets, no API), so
// the rules can be tested on the VM.
//
// TODO(backend): load the patient's existing disciplines (clinician +
// frequency), the episode dates and its visits, and save the new disciplines
// and their visits. Nothing here is sent anywhere yet.

import 'package:flutter/material.dart';

/// Whether a checkbox option is the Physician Order's "Add a New Discipline":
/// ticking it opens the Add Discipline popup instead of a text box.
bool isAddNewDiscipline(String label) =>
    label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase() ==
    'add a new discipline';

/// Every discipline an order can add, in the order the dropdown lists them.
const kOrderDisciplines = <String, String>{
  'SN': 'Skilled Nursing',
  'PT': 'Physical Therapy',
  'OT': 'Occupational Therapy',
  'ST': 'Speech Therapy',
  'MSW': 'Medical Social Worker',
  'HHA': 'Home Health Aide',
  'RD': 'Registered Dietitian',
};

/// Each discipline's colour (badge on the avatar, visit labels).
const kDisciplineColors = <String, Color>{
  'SN': Color(0xFF2E9E5B),
  'PT': Color(0xFFEF6C6C),
  'OT': Color(0xFFF39C3C),
  'ST': Color(0xFF3F6DB5),
  'MSW': Color(0xFF8E5BC4),
  'HHA': Color(0xFF12A3A3),
  'RD': Color(0xFFA0703A),
};

Color disciplineColor(String code) =>
    kDisciplineColors[code] ?? const Color(0xFF6F6C6C);

/// A discipline already on the patient's care team.
class ExistingDiscipline {
  final String code;
  final String clinician;
  final String frequency;
  const ExistingDiscipline(this.code, this.clinician, this.frequency);
}

/// Sample care team, as in the ProHealth design.
const kSampleExistingDisciplines = <ExistingDiscipline>[
  ExistingDiscipline('PT', 'Marrie Thomas', '(2w4,1w3)'),
  ExistingDiscipline('OT', 'John Smith', '(2w4,1w3)'),
  ExistingDiscipline('ST', 'Noah Scott', '(2w4,1w3)'),
];

/// The disciplines the dropdown still offers: not on the care team, not
/// added already.
List<String> availableDisciplines(
        Iterable<String> existing, Iterable<String> added) =>
    [
      for (final code in kOrderDisciplines.keys)
        if (!existing.contains(code) && !added.contains(code)) code,
    ];

/// One visit on the episode calendar.
class OrderVisit {
  final int id;
  final DateTime date; // day only
  final TimeOfDay start;
  final TimeOfDay end;
  final String discipline;
  final String clinician; // '' = no clinician yet

  const OrderVisit({
    required this.id,
    required this.date,
    required this.start,
    required this.end,
    required this.discipline,
    this.clinician = '',
  });

  OrderVisit copyWith({
    DateTime? date,
    TimeOfDay? start,
    TimeOfDay? end,
    String? discipline,
    String? clinician,
  }) =>
      OrderVisit(
        id: id,
        date: date ?? this.date,
        start: start ?? this.start,
        end: end ?? this.end,
        discipline: discipline ?? this.discipline,
        clinician: clinician ?? this.clinician,
      );
}

int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

/// Whether [end] is after [start] on the same day.
bool endAfterStart(TimeOfDay start, TimeOfDay end) =>
    _minutes(end) > _minutes(start);

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Visit numbers ("Visit #3") by date then start time, across disciplines.
Map<int, int> visitNumbers(Iterable<OrderVisit> visits) {
  final sorted = visits.toList()
    ..sort((a, b) {
      final byDay = a.date.compareTo(b.date);
      return byDay != 0 ? byDay : _minutes(a.start) - _minutes(b.start);
    });
  return {for (var i = 0; i < sorted.length; i++) sorted[i].id: i + 1};
}

/// The 60-day episode the calendar shows.
class OrderEpisode {
  final DateTime start;
  const OrderEpisode(this.start);

  DateTime get end => DateTime(start.year, start.month, start.day + 59);

  bool contains(DateTime day) =>
      !dayOnly(day).isBefore(dayOnly(start)) && !dayOnly(day).isAfter(end);

  /// 1-based day of the episode; 0 outside it.
  int dayNumber(DateTime day) => contains(day)
      ? DateTime.utc(day.year, day.month, day.day)
              .difference(DateTime.utc(start.year, start.month, start.day))
              .inDays +
          1
      : 0;

  /// Sunday before the start to Saturday after the end, day by day (by
  /// calendar date, so DST does not repeat or skip a day).
  List<DateTime> calendarDays() {
    final first = DateTime(start.year, start.month, start.day - start.weekday % 7);
    final last = DateTime(end.year, end.month, end.day + 6 - end.weekday % 7);
    return [
      for (var d = first;
          !d.isAfter(last);
          d = DateTime(d.year, d.month, d.day + 1))
        d,
    ];
  }
}

/// Sample episode around [today] with the care team's visits.
({OrderEpisode episode, List<OrderVisit> visits}) sampleEpisode(DateTime today) {
  final start = DateTime(today.year, today.month, today.day - 7);
  DateTime at(int offset) => DateTime(start.year, start.month, start.day + offset);
  const eight = TimeOfDay(hour: 8, minute: 0);
  const nine = TimeOfDay(hour: 9, minute: 0);
  const ten = TimeOfDay(hour: 10, minute: 0);
  const eleven = TimeOfDay(hour: 11, minute: 0);
  var id = 0;
  OrderVisit v(int offset, String code, TimeOfDay s, TimeOfDay e) {
    final who = kSampleExistingDisciplines.firstWhere((d) => d.code == code);
    return OrderVisit(
        id: ++id, date: at(offset), start: s, end: e,
        discipline: code, clinician: who.clinician);
  }

  return (
    episode: OrderEpisode(start),
    visits: [
      v(2, 'OT', eight, nine),
      v(8, 'PT', ten, eleven),
      v(10, 'OT', eight, nine),
      v(18, 'OT', ten, eleven),
      v(19, 'ST', eight, nine),
      v(23, 'OT', eight, nine),
      v(36, 'PT', ten, eleven),
    ],
  );
}

/// What the order holds once the calendar was saved: the new disciplines
/// and every visit on the calendar.
class NewDisciplineOrder {
  final List<String> added;
  final OrderEpisode episode;
  final List<OrderVisit> visits;
  const NewDisciplineOrder(
      {required this.added, required this.episode, required this.visits});

  /// The detail shown next to the ticked option.
  String get summary {
    final count = visits.where((v) => added.contains(v.discipline)).length;
    final names = added.join(', ');
    return '$names added · $count new visit${count == 1 ? '' : 's'} scheduled';
  }
}
