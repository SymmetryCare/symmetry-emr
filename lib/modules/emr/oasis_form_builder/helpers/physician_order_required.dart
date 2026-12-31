/// Physician Order (form 73): the Situation, Background, Assessment,
/// Recommendation (S-BAR) text (client, Dec 18, 2026) and the Verbal /
/// Non-Verbal choice (client, Dec 28, 2026) are required to Submit.
/// The top section (filled from the chart), Order Type and Plan of Care are
/// optional, so they never block Submit and are not listed under Not
/// Attempted Questions.
const int physicianOrderSbarQuestionId = 731136002;

const String physicianOrderChoiceRequiredMessage =
    'Select Verbal Order or Non-Verbal Order before submitting.';

/// Questions excluded from the generic unanswered-question check.
const Set<int> physicianOrderOptionalQuestionIds = {
  731136001, // top section: order date, patient, location, physician
  731136003, // Order Type (select all that apply)
  731136004, // Plan of Care
};

/// True for a question skipped by the generic unanswered-question check.
bool isOptionalQuestion(int questionId) =>
    physicianOrderOptionalQuestionIds.contains(questionId);
