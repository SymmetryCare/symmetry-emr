import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';

bool _isAide(VisitClinicianData c) =>
    c.employeeTypeAbbreviation.trim().toUpperCase() == 'HHA';

/// Clinician Name of Upcoming Supervisory Visits: with a home health aide on
/// the patient's care team, only the aide (the one being supervised);
/// otherwise the whole care team.
List<VisitClinicianData> supervisoryClinicians(
  List<VisitClinicianData> careTeam,
) {
  final aides = careTeam.where(_isAide).toList();
  return aides.isNotEmpty ? aides : careTeam;
}

/// Days from the last supervisory visit to the next one due: 14 with a home
/// health aide on the care team, else 30 (PTA / LVN / COTA).
int supervisionIntervalDays(List<VisitClinicianData> careTeam) =>
    careTeam.any(_isAide) ? 14 : 30;
