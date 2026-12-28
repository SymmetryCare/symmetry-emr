import 'package:symmetry_emr/app/services/time/us_date.dart';

/// Task 3.4: visits a Physician Order planned beyond the patient's
/// authorization. They stay off the calendar and Billing is asked at once
/// (`GET /authorization-requests?status=PENDING&patientId=`). Approve saves
/// the new authorization and plots the visits; Deny drops them.
class AuthorizationRequestRow {
  final int id;
  final String discipline;
  final List<DateTime> dates;
  final int requestedVisits;
  final int authorizedVisits;
  final int plottedVisits;
  final String status;

  const AuthorizationRequestRow({
    required this.id,
    required this.discipline,
    required this.dates,
    required this.requestedVisits,
    this.authorizedVisits = 0,
    this.plottedVisits = 0,
    this.status = 'PENDING',
  });

  /// One row of the API; null without an id.
  static AuthorizationRequestRow? fromJson(Map<String, dynamic> j) {
    final id = _int(j['id']);
    if (id <= 0) return null;
    final raw = j['dates'];
    final dates = <DateTime>[
      if (raw is List)
        for (final d in raw)
          if (_day(d) case final day?) day,
    ]..sort();
    return AuthorizationRequestRow(
      id: id,
      discipline: '${j['discipline'] ?? ''}',
      dates: dates,
      requestedVisits: j['requestedVisits'] == null ? dates.length : _int(j['requestedVisits']),
      authorizedVisits: _int(j['authorizedVisits']),
      plottedVisits: _int(j['plottedVisits']),
      status: '${j['status'] ?? 'PENDING'}',
    );
  }

  /// "PT: 3 extra visits".
  String get title => '$discipline: $requestedVisits extra ${requestedVisits == 1 ? 'visit' : 'visits'}';

  /// "01/05/2027, 01/07/2027".
  String get datesLabel => dates.map(usDate).join(', ');

  /// "8 authorized, 8 already plotted".
  String get countsLabel => '$authorizedVisits authorized, $plottedVisits already plotted';

  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  static DateTime? _day(Object? v) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch('${v ?? ''}');
    if (m == null) return null;
    return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }
}

/// The rows of a `GET /authorization-requests` answer.
List<AuthorizationRequestRow> authorizationRequestsFromApi(Object? data) => [
      if (data is List)
        for (final r in data)
          if (r is Map)
            if (AuthorizationRequestRow.fromJson(Map<String, dynamic>.from(r)) case final row?) row,
    ];

/// "2027-01-05".
String apiDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// What Billing types to approve; null when it is complete, else the problem.
String? approveProblem({required String visits, required DateTime? from, required DateTime? to}) {
  final n = int.tryParse(visits.trim());
  if (n == null || n <= 0) return 'Enter the number of visits authorized.';
  if (from == null || to == null) return 'Pick the effective dates.';
  if (to.isBefore(from)) return 'The end date is before the start date.';
  return null;
}
