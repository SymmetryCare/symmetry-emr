import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';

/// Roles that review a form after the clinician; they are not its author.
const Set<String> kReviewerRoles = {'QA Coordinator', 'Certified Coder'};

/// The clinician/staff who wrote the note. The API lists assignments newest
/// first, so once a form is submitted the QA Coordinator (and later the coder)
/// comes before the author; skip them. Falls back to the first assignment.
AssignedTo? noteProvider(List<AssignedTo> assignedTo) {
  for (final a in assignedTo) {
    if (!kReviewerRoles.contains(a.role.trim())) return a;
  }
  return assignedTo.isNotEmpty ? assignedTo.first : null;
}
