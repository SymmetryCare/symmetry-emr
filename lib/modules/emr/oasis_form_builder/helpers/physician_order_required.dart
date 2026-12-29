/// The generic unanswered-question check requires the S-BAR text.
const int physicianOrderSbarQuestionId = 731136002;

const int physicianOrderVerbalQuestionId = 731136005;
const String physicianOrderChoiceRequiredMessage =
    'Select Verbal Order or Non-Verbal Order before submitting.';

/// Questions excluded from the generic unanswered-question check.
const Set<int> physicianOrderOptionalQuestionIds = {
  731136001, // top section: order date, patient, location, physician
  731136003, // Order Type (select all that apply)
  731136004, // Plan of Care
  physicianOrderVerbalQuestionId, // Validated separately on Submit.
};

/// True for a question skipped by the generic unanswered-question check.
bool isOptionalQuestion(int questionId) =>
    physicianOrderOptionalQuestionIds.contains(questionId);
