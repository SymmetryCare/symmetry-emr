import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';

/// Disciplines a supervisory visit supervises: home health aides and the
/// PT / OT / nursing assistants.
const kSupervisedDisciplines = {'HHA', 'PTA', 'LVN', 'COTA'};

/// The patient's care team members a supervisory visit supervises.
List<VisitClinicianData> supervisedStaff(List<VisitClinicianData> careTeam) =>
    careTeam
        .where((c) => kSupervisedDisciplines
            .contains(c.employeeTypeAbbreviation.trim().toUpperCase()))
        .toList();

/// Days from the last supervisory visit to the next one due: 14 when a home
/// health aide is supervised, else 30 (PTA / LVN / COTA).
int supervisionIntervalDays(List<VisitClinicianData> supervised) =>
    supervised.any((c) => c.employeeTypeAbbreviation.trim().toUpperCase() == 'HHA')
        ? 14
        : 30;
