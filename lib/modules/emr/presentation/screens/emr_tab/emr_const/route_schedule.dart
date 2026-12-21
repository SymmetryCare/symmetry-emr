// Map > Optimize Routes: the day's visits put in the best order with new
// times (pure, so it is tested on the VM). The order comes from planRoute
// (shortest drive); times run from the start of the clinician's working day,
// each visit after the drive to it. A locked visit (a patient who can only
// be seen at 9 AM), and one already done, missed or started, keeps its time;
// the others are fitted around it. The result is a preview: nothing is saved
// until the clinician applies it.

import 'emr_route_planner.dart';

/// One visit of the day.
class ScheduleStop {
  const ScheduleStop({
    required this.id,
    required this.lat,
    required this.lng,
    required this.start,
    required this.end,
    this.fixed = false,
  });

  final int id;
  final double lat;
  final double lng;
  final DateTime start;
  final DateTime end;

  /// Keeps its time: locked, or done / missed / started.
  final bool fixed;

  /// The visit's length (its end less its start), at least 15 minutes.
  Duration get length {
    final d = end.difference(start);
    return d < const Duration(minutes: 15) ? const Duration(minutes: 15) : d;
  }
}

/// A visit's place in the optimized day.
class ScheduledVisit {
  const ScheduledVisit({
    required this.id,
    required this.start,
    required this.end,
    required this.oldStart,
    required this.oldEnd,
    required this.fixed,
    required this.afterHours,
  });

  final int id;
  final DateTime start;
  final DateTime end;
  final DateTime oldStart;
  final DateTime oldEnd;
  final bool fixed;

  /// Ends after the working day: it did not fit.
  final bool afterHours;

  bool get changed => start != oldStart || end != oldEnd;
}

/// The optimized day, in the order to drive it.
class RouteSchedule {
  const RouteSchedule(this.visits);

  final List<ScheduledVisit> visits;

  /// The visits whose time changes (what Apply saves).
  List<ScheduledVisit> get changes =>
      [for (final v in visits) if (!v.fixed && v.changed) v];

  int get afterHours => visits.where((v) => v.afterHours).length;

  static const empty = RouteSchedule([]);
}

/// Driving minutes between two places: straight line x [roadFactor] at
/// [kmPerHour], rounded up to 5; 0 for the same place.
int driveMinutes(double lat1, double lng1, double lat2, double lng2,
    {double kmPerHour = 40, double roadFactor = 1.3}) {
  final km = haversineKm(lat1, lng1, lat2, lng2) * roadFactor;
  if (km < 0.05) return 0;
  final minutes = km / kmPerHour * 60;
  return ((minutes / 5).ceil() * 5).clamp(5, 24 * 60);
}

DateTime _roundUp(DateTime t, int step) {
  final m = t.minute % step;
  final base = DateTime(t.year, t.month, t.day, t.hour, t.minute);
  return m == 0 && t.second == 0 ? base : base.add(Duration(minutes: step - m));
}

/// The day's visits in the best order with times. [workStart] / [workEnd]
/// are minutes after midnight of [day]; on today nothing starts before
/// [now]. Visits are kept on their own day.
RouteSchedule scheduleRoute({
  required double fromLat,
  required double fromLng,
  required List<ScheduleStop> stops,
  required DateTime day,
  required int workStart,
  required int workEnd,
  required DateTime now,
  int step = 5,
}) {
  if (stops.isEmpty) return RouteSchedule.empty;
  final midnight = DateTime(day.year, day.month, day.day);
  final dayEnd = midnight.add(Duration(minutes: workEnd));
  var cursor = midnight.add(Duration(minutes: workStart));
  if (now.isAfter(cursor)) cursor = _roundUp(now, step);
  var atLat = fromLat, atLng = fromLng;

  final fixed = [for (final s in stops) if (s.fixed) s]
    ..sort((a, b) => a.start.compareTo(b.start));
  final movable = [for (final s in stops) if (!s.fixed) s];
  final out = <ScheduledVisit>[];

  ScheduledVisit keep(ScheduleStop s) => ScheduledVisit(
        id: s.id,
        start: s.start,
        end: s.end,
        oldStart: s.start,
        oldEnd: s.end,
        fixed: true,
        afterHours: false,
      );

  // Fixed visits already under way or past: the day goes on from them.
  while (fixed.isNotEmpty && fixed.first.start.isBefore(cursor)) {
    final f = fixed.removeAt(0);
    out.add(keep(f));
    atLat = f.lat;
    atLng = f.lng;
    if (f.end.isAfter(cursor)) cursor = f.end;
  }

  // Preference: the shortest drive through the visits left, from where the
  // clinician is. Planned again after each visit that keeps its time (a
  // patient seen at 8:30 moves the clinician there: the next stops are the
  // ones near that patient, not the ones near home).
  final byId = {for (final s in movable) s.id: s};
  List<ScheduleStop> preferenceFrom(
          double lat, double lng, Iterable<ScheduleStop> stops) =>
      [
        for (final id in planRoute(
          fromLat: lat,
          fromLng: lng,
          stops: [for (final s in stops) RouteStop(id: s.id, lat: s.lat, lng: s.lng)],
        ).order)
          byId[id]!,
      ];
  var left = preferenceFrom(atLat, atLng, movable);

  while (left.isNotEmpty) {
    final next = fixed.isEmpty ? null : fixed.first;
    ScheduleStop? pick;
    DateTime? pickStart;
    for (final s in left) {
      final start = _roundUp(
          cursor.add(Duration(minutes: driveMinutes(atLat, atLng, s.lat, s.lng))),
          step);
      final end = start.add(s.length);
      final fits = next == null ||
          !end
              .add(Duration(
                  minutes: driveMinutes(s.lat, s.lng, next.lat, next.lng)))
              .isAfter(next.start);
      if (fits) {
        pick = s;
        pickStart = start;
        break;
      }
    }
    if (pick == null) {
      // Nothing fits before the next locked visit: drive there and go on
      // after it.
      final f = fixed.removeAt(0);
      out.add(keep(f));
      atLat = f.lat;
      atLng = f.lng;
      if (f.end.isAfter(cursor)) cursor = f.end;
      left = preferenceFrom(atLat, atLng, left);
      continue;
    }
    final end = pickStart!.add(pick.length);
    out.add(ScheduledVisit(
      id: pick.id,
      start: pickStart,
      end: end,
      oldStart: pick.start,
      oldEnd: pick.end,
      fixed: false,
      afterHours: end.isAfter(dayEnd),
    ));
    left.remove(pick);
    cursor = end;
    atLat = pick.lat;
    atLng = pick.lng;
  }
  out.addAll(fixed.map(keep));
  return RouteSchedule(out);
}
