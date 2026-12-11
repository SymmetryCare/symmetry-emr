import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';

String _abbr(VisitClinicianData c) =>
    c.employeeTypeAbbreviation.trim().toUpperCase();

bool _isAide(VisitClinicianData c) => _abbr(c) == 'HHA';

/// Staff a supervisory visit is about: the home health aide and the
/// assistants who work under a licensed clinician (LVN / LPN under the RN,
/// PTA under the PT, COTA under the OT).
const _supervisedTypes = {'HHA', 'LVN', 'LPN', 'PTA', 'COTA'};

bool isSupervisedStaff(VisitClinicianData c) =>
    _supervisedTypes.contains(_abbr(c));

/// Clinicians of Upcoming Supervisory Visits: the supervised staff on the
/// patient's care team (aides and assistants), each once; with none, the
/// whole care team.
List<VisitClinicianData> supervisoryClinicians(
  List<VisitClinicianData> careTeam,
) {
  final seen = <int>{};
  final supervised = [
    for (final c in careTeam)
      if (isSupervisedStaff(c) && (c.employeeId <= 0 || seen.add(c.employeeId))) c,
  ];
  return supervised.isNotEmpty ? supervised : careTeam;
}

/// Days from the last supervisory visit to the next one due for one
/// clinician: 14 for a home health aide, else 30 (LVN / PTA / COTA).
int supervisionIntervalFor(VisitClinicianData clinician) =>
    _isAide(clinician) ? 14 : 30;

/// Days from the last supervisory visit to the next one due for a patient
/// whose rows are not split per clinician yet: 14 with a home health aide on
/// the care team, else 30.
int supervisionIntervalDays(List<VisitClinicianData> careTeam) =>
    careTeam.any(_isAide) ? 14 : 30;

/// One row of Upcoming Supervisory Visits: a patient's [row] and the one
/// [clinician] it is about, or null while the care team is not known.
class SupervisoryRow<T> {
  const SupervisoryRow(this.row, this.clinician);

  final T row;
  final VisitClinicianData? clinician;
}

/// One row per supervised clinician: a patient with three assistants gets
/// three rows. A patient whose care team is not loaded yet ([teamOf] null),
/// or has nobody to list, keeps a single row with no clinician.
List<SupervisoryRow<T>> supervisoryRows<T>(
  List<T> rows,
  List<VisitClinicianData>? Function(T row) teamOf,
) =>
    [
      for (final row in rows)
        ...switch (teamOf(row)) {
          null => [SupervisoryRow<T>(row, null)],
          final team when supervisoryClinicians(team).isEmpty => [
              SupervisoryRow<T>(row, null)
            ],
          final team => [
              for (final c in supervisoryClinicians(team))
                SupervisoryRow<T>(row, c),
            ],
        },
    ];

/// Due By of a follow-up visit: the last one + [days]; with none on record
/// yet, the visit [scheduled] to do it. Null when neither is known.
DateTime? followUpDueDate(DateTime? last, int days, DateTime? scheduled) =>
    last?.add(Duration(days: days)) ?? scheduled;

/// True when [due] is before [today] (date only): the follow-up is past due.
bool isPastDue(DateTime? due, DateTime today) =>
    due != null &&
    due.isBefore(DateTime(today.year, today.month, today.day));
