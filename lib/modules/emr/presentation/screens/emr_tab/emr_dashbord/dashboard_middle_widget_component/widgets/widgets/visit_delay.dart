import 'package:symmetry_emr/app/services/time/clinic_time.dart';

/// New Visit Requests: whether [picked] (a day) is outside the dates the
/// visit was requested for, [from]..[to] by calendar day. Then the visit is
/// delayed: the clinician says why and a Physician Order is started.
/// Unknown dates: nothing to compare, not delayed (as the backend).
bool isVisitDelayed(String? from, String? to, DateTime picked) {
  final first = ClinicTime.parse(from);
  if (first == null) return false;
  final parsedLast = ClinicTime.parse(to);
  final last = parsedLast == null || parsedLast.isBefore(first) ? first : parsedLast;
  int day(DateTime d) => d.year * 10000 + d.month * 100 + d.day;
  return day(picked) < day(first) || day(picked) > day(last);
}
