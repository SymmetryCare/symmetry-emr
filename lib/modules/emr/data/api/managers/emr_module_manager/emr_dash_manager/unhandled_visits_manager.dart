import 'package:flutter/widgets.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/dashboard_emr_repo.dart';

/// A visit from an earlier day that was not started, rescheduled or marked
/// missed. The clinician must deal with it before using the EMR.
class UnhandledVisit {
  const UnhandledVisit({
    required this.visitId,
    required this.patientId,
    required this.patientName,
    required this.visitTypeName,
    required this.from,
    this.to,
  });

  final int visitId;
  final int patientId;
  final String patientName;
  final String visitTypeName;

  /// Scheduled start and end, clinic time (see [ClinicTime]).
  final DateTime from;
  final DateTime? to;
}

/// Reads the server's list, oldest visit first. Rows that are not really
/// waiting (today or later, started, completed, missed) or that cannot be
/// acted on (no id or date) are dropped: a visit listed by mistake would keep
/// the clinician out of the EMR.
List<UnhandledVisit> parseUnhandledVisits(Object? body, {DateTime? today}) {
  final rows = body is Map ? body['visits'] : body;
  if (rows is! List) return const [];
  final startOfToday = today ?? ClinicTime.today();
  final visits = <UnhandledVisit>[];
  for (final row in rows) {
    if (row is! Map) continue;
    final visitId = _int(row['visitId']);
    final from = ClinicTime.parse(row['visiteDateTimeFrom']?.toString());
    if (visitId <= 0 || from == null || !from.isBefore(startOfToday)) continue;
    if (row['onWay'] == true ||
        row['isVisitCompleted'] == true ||
        row['isVisitMissed'] == true) {
      continue;
    }
    visits.add(UnhandledVisit(
      visitId: visitId,
      patientId: _int(row['patientId']),
      patientName: row['patientName']?.toString().trim() ?? '',
      visitTypeName: row['visitTypeName']?.toString().trim() ?? '',
      from: from,
      to: ClinicTime.parse(row['visitDateTimeTo']?.toString()),
    ));
  }
  visits.sort((a, b) => a.from.compareTo(b.from));
  return visits;
}

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

/// The signed-in clinician's visits from before today that still need to be
/// handled. Throws when the list could not be loaded.
Future<List<UnhandledVisit>> getUnhandledVisits(BuildContext context) async {
  // The clinic's date goes along: the server's own clock is in UTC, where
  // "today" starts in the middle of a US afternoon.
  final response = await Api(context)
      .get(path: EMRDashboardRepo.unhandledVisits(date: ClinicTime.ymd()));
  return parseUnhandledVisits(response.data);
}
