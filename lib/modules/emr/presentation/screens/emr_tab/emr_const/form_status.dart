/// Backend form statuses that mean the clinician is done with the form.
///
/// One list for every place that shows Completed / Pending, so the chart
/// tabs and the Patient Forms tab can't disagree.
const Set<String> kCompletedFormStatuses = {
  'SUBMITTED_BY_CLINICIAN',
  'QA_APPROVED',
  'ASSIGNED_TO_CODER',
  'COMPLETED',
  'SUBMITTED',
};

/// Upper-cases and turns spaces/hyphens into underscores, so "Completed",
/// "completed" and "Submitted by clinician" match the list above.
String normalizeFormStatus(String? status) =>
    (status ?? '').trim().toUpperCase().replaceAll(RegExp(r'[\s-]+'), '_');

/// True when [status] (as the API sends it) means the form is completed.
bool isFormStatusCompleted(String? status) =>
    kCompletedFormStatuses.contains(normalizeFormStatus(status));
