/// Backend form statuses that mean the clinician is done with the form.
///
/// One list for every place that shows Completed / Pending, so the chart
/// tabs and the Patient Forms tab can't disagree.
const Set<String> kCompletedFormStatuses = {
  'SUBMITTED_BY_CLINICIAN',
  'UNDER_QA_REVIEW',
  'CODER_CORRECTED',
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

/// Where a submitted form is in QA, for the badge on the chart tabs.
enum QaState { none, pending, approved }

/// QA has approved the form. An OASIS that needs codes goes to the coder
/// before QA, so a coder's correction (CODER_SENT_FOR_CORRECTION /
/// CODER_CORRECTED) is not past QA. QA_APPROVED and ASSIGNED_TO_CODER are
/// forms QA approved under the old order (QA, then coder).
const Set<String> kQaApprovedFormStatuses = {
  'QA_APPROVED',
  'ASSIGNED_TO_CODER',
  'F2F_NEEDED',
  'ACCEPTABLE_PDX_NEEDED',
  'COMPLETED',
};

/// The clinician has submitted and the form is waiting on the coder or QA
/// (UNDER_QA_REVIEW: coded, with QA).
const Set<String> kQaPendingFormStatuses = {
  'SUBMITTED_BY_CLINICIAN',
  'SUBMITTED',
  'UNDER_QA_REVIEW',
  'CORRECTED',
  'CODER_CORRECTED',
};

/// QA state from the form status alone: having a QA Coordinator assigned
/// does not mean QA has approved the form.
QaState formQaState(String? status) {
  final s = normalizeFormStatus(status);
  if (kQaApprovedFormStatuses.contains(s)) return QaState.approved;
  if (kQaPendingFormStatuses.contains(s)) return QaState.pending;
  return QaState.none;
}
