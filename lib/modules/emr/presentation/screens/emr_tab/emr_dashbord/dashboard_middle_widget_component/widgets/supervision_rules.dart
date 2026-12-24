import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

String _abbr(VisitClinicianData c) =>
    c.employeeTypeAbbreviation.trim().toUpperCase();

bool _isAide(VisitClinicianData c) => _abbr(c) == 'HHA';

/// Staff a supervisory visit is about: the home health aide and the
/// assistants who work under a licensed clinician (LVN / LPN under the RN,
/// PTA under the PT, COTA under the OT).
const _supervisedTypes = {'HHA', 'LVN', 'LPN', 'PTA', 'COTA'};

bool isSupervisedStaff(VisitClinicianData c) =>
    _supervisedTypes.contains(_abbr(c));

/// Who each discipline supervises: RN the LVN (LPN) and the aide, PT the
/// PTA and the aide, OT the COTA and the aide, ST the aide only.
const _supervisedBy = {
  'RN': {'LVN', 'LPN', 'HHA'},
  'PT': {'PTA', 'HHA'},
  'OT': {'COTA', 'HHA'},
  'ST': {'HHA'},
};

bool _known(String? discipline) => (discipline ?? '').trim().isNotEmpty;

/// Whether a [supervisor] of this discipline (RN, PT, ...) supervises [c].
/// With none (office staff, or not known yet) any supervised staff counts;
/// a discipline that supervises nobody (LVN, HHA, MSW, ...) supervises none.
bool supervisesStaff(String? supervisor, VisitClinicianData c) {
  if (!_known(supervisor)) return isSupervisedStaff(c);
  return _supervisedBy[supervisor!.trim().toUpperCase()]?.contains(_abbr(c)) ??
      false;
}

/// Clinicians of Upcoming Supervisory Visits: the staff on the patient's
/// care team the signed-in [supervisor] supervises, each once. With no
/// supervisor discipline known, any aide or assistant, and with none of
/// those the whole care team.
List<VisitClinicianData> supervisoryClinicians(
  List<VisitClinicianData> careTeam, {
  String? supervisor,
}) {
  final seen = <int>{};
  final supervised = [
    for (final c in careTeam)
      if (supervisesStaff(supervisor, c) &&
          (c.employeeId <= 0 || seen.add(c.employeeId)))
        c,
  ];
  return supervised.isNotEmpty || _known(supervisor) ? supervised : careTeam;
}

/// The Supervisory Visit form the signed-in clinician fills in, from their
/// Patient Forms menu (RN 76, PT 77, OT 78, ST 79), or null when their
/// discipline has none (assistants, aides, social workers, dietitians).
int? supervisoryFormIdIn(NewFormsMenu menu) {
  for (final column in menu.columns) {
    for (final entry in column) {
      if (entry.label.trim().toLowerCase() == 'supervisory visit') {
        return entry.formId;
      }
    }
  }
  return null;
}

/// The form for supervising [clinician] (implementation plan 1.4: the form
/// follows who is supervised): LVN 76, PTA 77, COTA 78, HHA 80 (HHA
/// Supervisory Assessment). Anyone else, or no clinician yet: [own], the
/// signed-in clinician's Supervisory Visit. Null when [own] is null: their
/// discipline supervises nobody, so no note.
int? supervisoryFormForClinician(VisitClinicianData? clinician, int? own) {
  if (own == null || clinician == null) return own;
  return const {'LVN': 76, 'LPN': 76, 'PTA': 77, 'COTA': 78, 'HHA': 80}[
          _abbr(clinician)] ??
      own;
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
/// three rows. A patient whose care team is not loaded yet ([teamOf] null)
/// keeps a single row with no clinician. With nobody to list it keeps that
/// row too, unless the [supervisor]'s discipline is known: then the patient
/// has no one they supervise (a PT's patient with only an LVN) and is left
/// out.
List<SupervisoryRow<T>> supervisoryRows<T>(
  List<T> rows,
  List<VisitClinicianData>? Function(T row) teamOf, {
  String? supervisor,
}) =>
    [
      for (final row in rows)
        ...switch (teamOf(row)) {
          null => [SupervisoryRow<T>(row, null)],
          final team
              when supervisoryClinicians(team, supervisor: supervisor)
                  .isEmpty =>
            _known(supervisor) ? <SupervisoryRow<T>>[] : [SupervisoryRow<T>(row, null)],
          final team => [
              for (final c
                  in supervisoryClinicians(team, supervisor: supervisor))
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
