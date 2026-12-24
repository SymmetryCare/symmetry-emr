import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

import 'dashboard_summary_model.dart';

// Who is supervised, by whom and how often comes from the Clinician Type
// Master (plan 2.4); [master] defaults to ClinicianMaster.current.

String _abbr(VisitClinicianData c) => c.employeeTypeAbbreviation;

/// Staff a supervisory visit is about: the home health aide and the
/// assistants who work under a licensed clinician (LVN / LPN under the RN,
/// PTA under the PT, COTA under the OT): whoever needs a supervisor.
bool isSupervisedStaff(VisitClinicianData c, [ClinicianMaster? master]) =>
    (master ?? ClinicianMaster.current).rulesOf(_abbr(c))?.requiresSupervisor ??
    false;

bool _known(String? discipline) => (discipline ?? '').trim().isNotEmpty;

/// Whether a [supervisor] of this discipline (RN, PT, ...) supervises [c].
/// With none (office staff, or not known yet) any supervised staff counts;
/// a discipline that supervises nobody (LVN, HHA, MSW, ...) supervises none.
/// (RN the LVN and the aide, PT the PTA and the aide, OT the COTA and the
/// aide, ST the aide only.)
bool supervisesStaff(String? supervisor, VisitClinicianData c,
    [ClinicianMaster? master]) {
  if (!_known(supervisor)) return isSupervisedStaff(c, master);
  return (master ?? ClinicianMaster.current).supervises(supervisor, _abbr(c));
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

/// The Supervisory Visit form of each supervising discipline (forms.data).
const _supervisoryFormOf = {'RN': 76, 'PT': 77, 'OT': 78, 'ST': 79};

/// HHA Supervisory Assessment (plan 1.4).
const _aideSupervisoryForm = 80;

/// The form for supervising [clinician] (implementation plan 1.4: the form
/// follows who is supervised): an assistant, the form of the discipline it
/// works under (LVN 76, PTA 77, COTA 78); an aide (supervised, not an
/// assistant), HHA Supervisory Assessment 80. Anyone else, or no clinician
/// yet: [own], the signed-in clinician's Supervisory Visit. Null when [own]
/// is null: their discipline supervises nobody, so no note.
int? supervisoryFormForClinician(VisitClinicianData? clinician, int? own,
    [ClinicianMaster? master]) {
  if (own == null || clinician == null) return own;
  final m = master ?? ClinicianMaster.current;
  final abbr = _abbr(clinician);
  if (m.isAssistant(abbr)) return _supervisoryFormOf[m.leadOf(abbr)] ?? own;
  if (m.rulesOf(abbr)?.requiresSupervisor ?? false) return _aideSupervisoryForm;
  return own;
}

/// Days between supervisory visits when the master gives none.
const _defaultSupervisionDays = 30;

/// Days from the last supervisory visit to the next one due for one
/// clinician: their master row's interval (HHA 14, LVN / PTA / COTA 30).
int supervisionIntervalFor(VisitClinicianData clinician,
        [ClinicianMaster? master]) =>
    (master ?? ClinicianMaster.current)
        .rulesOf(_abbr(clinician))
        ?.supervisionIntervalDays ??
    _defaultSupervisionDays;

/// Days from the last supervisory visit to the next one due for a patient
/// whose rows are not split per clinician yet: the shortest interval of the
/// supervised staff on the care team (14 with a home health aide), else 30.
int supervisionIntervalDays(List<VisitClinicianData> careTeam,
    [ClinicianMaster? master]) {
  final days = [
    for (final c in careTeam)
      if (isSupervisedStaff(c, master)) supervisionIntervalFor(c, master),
  ];
  return days.isEmpty
      ? _defaultSupervisionDays
      : days.reduce((a, b) => a < b ? a : b);
}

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

/// The server's due item for a row of Upcoming Reassessments
/// ([reassessment]) or Upcoming Supervisory Visits (plan 4.2), from the
/// patient's [items]. A reassessment row matches its discipline's therapy
/// clock (a PTA's visit: the PT's); a supervisory row its supervised
/// clinician's. With no [discipline] known yet, the soonest of the kind.
/// Null when the server has none for it (an RN's reassessment, or a server
/// that does not send them yet): the row works its date out as before.
SummaryDue? serverDueFor(
  List<SummaryDue> items, {
  required bool reassessment,
  String? discipline,
  ClinicianMaster? master,
}) {
  final mine = [
    for (final d in items)
      if (d.isReassessment == reassessment) d,
  ];
  if (mine.isEmpty) return null;
  final code = ClinicianMaster.codeOf(discipline);
  if (code.isEmpty) return mine.first;
  final wanted =
      reassessment ? (master ?? ClinicianMaster.current).leadOf(code) : code;
  for (final d in mine) {
    if (d.discipline == wanted) return d;
  }
  return null;
}

/// Due By of a follow-up visit: the last one + [days]; with none on record
/// yet, the visit [scheduled] to do it. Null when neither is known.
DateTime? followUpDueDate(DateTime? last, int days, DateTime? scheduled) =>
    last?.add(Duration(days: days)) ?? scheduled;

/// True when [due] is before [today] (date only): the follow-up is past due.
bool isPastDue(DateTime? due, DateTime today) =>
    due != null &&
    due.isBefore(DateTime(today.year, today.month, today.day));
