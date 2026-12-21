// Physician Order → Order Type → "Add a New Discipline": the data behind the
// Add popup and the episode calendar, and the rules on it (no widgets, no
// API calls), so they can be tested on the VM. The API side is
// new_discipline_api.dart.

import 'package:flutter/material.dart';

/// Whether a checkbox option is the Physician Order's "Add a New Discipline":
/// ticking it opens the Add Discipline popup instead of a text box.
bool isAddNewDiscipline(String label) =>
    label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase() ==
    'add a new discipline';

/// Used when the server gives a discipline no colour.
const _kFallbackColors = <String, Color>{
  'SN': Color(0xFF2E9E5B),
  'RN': Color(0xFF2E9E5B),
  'LVN': Color(0xFF5BA97B),
  'PT': Color(0xFFEF6C6C),
  'PTA': Color(0xFFF0569A),
  'OT': Color(0xFFF39C3C),
  'COTA': Color(0xFFF7B267),
  'ST': Color(0xFF3F6DB5),
  'MSW': Color(0xFF8E5BC4),
  'HHA': Color(0xFF12A3A3),
  'RD': Color(0xFFA0703A),
};

/// Colours the server sent ("#6c5ce7"), by abbreviation; filled as data loads.
final Map<String, Color> _serverColors = {};

/// "#6c5ce7" / "6c5ce7" / "#ff6c5ce7" → Color; null when unreadable.
Color? parseHexColor(String? hex) {
  var h = (hex ?? '').trim().replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return null;
  final v = int.tryParse(h, radix: 16);
  return v == null ? null : Color(v);
}

/// Remembers the server's colour for [code] (ignored when unreadable).
void rememberDisciplineColor(String code, String? hex) {
  final c = parseHexColor(hex);
  if (code.isNotEmpty && c != null) _serverColors[code.toUpperCase()] = c;
}

/// Each discipline's colour (avatar badge, visit labels): the server's, else
/// a fixed one, else grey.
Color disciplineColor(String code) =>
    _serverColors[code.toUpperCase()] ??
    _kFallbackColors[code.toUpperCase()] ??
    const Color(0xFF6F6C6C);

/// A discipline the order can add (an employee type).
class DisciplineOption {
  final int id; // employeeTypeId
  final String code; // abbreviation: PT, OT, HHA...
  final String name; // Physical Therapy...
  const DisciplineOption({required this.id, required this.code, required this.name});
}

/// A discipline already on the patient's care team.
class ExistingDiscipline {
  final String code;
  final String clinician; // '' = no clinician assigned yet
  final String frequency; // '' = none on the Plan of Care
  final String imgUrl;
  const ExistingDiscipline(this.code, this.clinician, this.frequency,
      {this.imgUrl = ''});
}

/// The disciplines the dropdown still offers: not on the care team, not
/// added already.
List<DisciplineOption> availableDisciplines(List<DisciplineOption> all,
        Iterable<String> existing, Iterable<String> added) =>
    [
      for (final o in all)
        if (!existing.contains(o.code) && !added.contains(o.code)) o,
    ];

/// The frequency shown next to a care-team clinician: the Plan of Care's
/// order without its "eff ..." date, in brackets ("(2w4, 1w3)").
String frequencyLabel(String order) {
  final text = order.replaceAll(RegExp(r'\s*eff\b.*$', caseSensitive: false), '').trim();
  return text.isEmpty ? '' : '($text)';
}

/// One visit on the episode calendar. [serverId] null = added here, not on
/// the server yet.
class OrderVisit {
  final int id; // local key: the server's visit id, or a negative one
  final int? serverId;
  final DateTime date; // day only
  final TimeOfDay start;
  final TimeOfDay end;
  final String discipline;
  final String clinician; // '' = no clinician yet
  /// Completed / missed, or the server does not let this user move it.
  final bool locked;
  final String status; // 'Completed', 'Missed' or ''
  /// A server visit whose date or time was changed here (saved on Save).
  final bool moved;

  const OrderVisit({
    required this.id,
    this.serverId,
    required this.date,
    required this.start,
    required this.end,
    required this.discipline,
    this.clinician = '',
    this.locked = false,
    this.status = '',
    this.moved = false,
  });

  bool get isNew => serverId == null;

  OrderVisit copyWith({
    DateTime? date,
    TimeOfDay? start,
    TimeOfDay? end,
    String? discipline,
    String? clinician,
    bool? moved,
  }) =>
      OrderVisit(
        id: id,
        serverId: serverId,
        date: date ?? this.date,
        start: start ?? this.start,
        end: end ?? this.end,
        discipline: discipline ?? this.discipline,
        clinician: clinician ?? this.clinician,
        locked: locked,
        status: status,
        moved: moved ?? this.moved,
      );

  /// Start and end as wall-clock DateTimes on [date].
  DateTime get startAt => DateTime(date.year, date.month, date.day, start.hour, start.minute);
  DateTime get endAt => DateTime(date.year, date.month, date.day, end.hour, end.minute);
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

/// The episode the calendar shows (60 days unless the server says otherwise).
class OrderEpisode {
  final DateTime start;
  final DateTime end;
  OrderEpisode(DateTime start, [DateTime? end])
      : start = dayOnly(start),
        end = dayOnly(end ?? DateTime(start.year, start.month, start.day + 59));

  bool contains(DateTime day) =>
      !dayOnly(day).isBefore(start) && !dayOnly(day).isAfter(end);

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

/// A date from the server: ISO ("2025-04-29", "2025-04-29T00:00:00Z") or US
/// ("04/29/2025"); null when unreadable.
DateTime? parseServerDate(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return null;
  final iso = DateTime.tryParse(text);
  if (iso != null) return DateTime(iso.year, iso.month, iso.day);
  final m = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(text);
  if (m == null) return null;
  return DateTime(int.parse(m.group(3)!), int.parse(m.group(1)!), int.parse(m.group(2)!));
}

/// Everything the Add popup and the calendar start from.
class NewDisciplineSetup {
  final int patientId;
  final List<ExistingDiscipline> careTeam;
  final List<DisciplineOption> options;
  final OrderEpisode episode;
  const NewDisciplineSetup({
    required this.patientId,
    required this.careTeam,
    required this.options,
    required this.episode,
  });

  String nameOf(String code) =>
      options.firstWhere((o) => o.code == code,
          orElse: () => DisciplineOption(id: 0, code: code, name: code)).name;
}

/// A reschedule reason for a moved visit.
typedef MoveReason = ({int id, String label});

/// Where the flow gets and sends its data: the API (new_discipline_api.dart),
/// or a fake in tests.
abstract class NewDisciplineSource {
  /// Care team, disciplines and the current episode. Throws a message the
  /// user can read when they can't be loaded.
  Future<NewDisciplineSetup> loadSetup(BuildContext context);

  /// The patient's visits in the setup's episode.
  Future<List<OrderVisit>> loadVisits(
      BuildContext context, NewDisciplineSetup setup);

  /// Saves a moved server visit; null when saved, else why not.
  Future<String?> moveVisit(BuildContext context, OrderVisit visit,
      {int? reasonId});

  /// The reschedule reasons offered when a visit is moved (may be empty).
  Future<List<MoveReason>> loadReasons(BuildContext context);
}

/// What the order holds once the calendar was saved: the new disciplines
/// and the visits planned for them.
class NewDisciplineOrder {
  final List<String> added;
  final OrderEpisode episode;
  final List<OrderVisit> visits;
  const NewDisciplineOrder(
      {required this.added, required this.episode, required this.visits});

  List<OrderVisit> get newVisits =>
      visits.where((v) => v.isNew).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

  /// The detail kept next to the ticked option, which is saved with the
  /// Physician Order: the new disciplines and each planned visit, so the
  /// order says what was asked for until visits can be created directly.
  String get summary {
    String two(int n) => n.toString().padLeft(2, '0');
    String time(TimeOfDay t) {
      final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
      return '$h:${two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
    }

    final planned = [
      for (final v in newVisits)
        '${v.discipline} ${two(v.date.month)}/${two(v.date.day)}/${v.date.year} '
            '${time(v.start)}-${time(v.end)}',
    ];
    final head = '${added.join(', ')} added';
    return planned.isEmpty ? head : '$head · visits: ${planned.join('; ')}';
  }
}
