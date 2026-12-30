/// Physician Order (form 73): the Situation, Background, Assessment,
/// Recommendation (S-BAR) text (client, Dec 18, 2026) and the Verbal /
/// Non-Verbal choice (client, Dec 28, 2026) are required to Submit.
/// The top section (filled from the chart), Order Type and Plan of Care are
/// optional, so they never block Submit and are not listed under Not
/// Attempted Questions.
const int physicianOrderSbarQuestionId = 731136002;

/// The Physician Order's optional questions, by question_type_id.
const Set<int> physicianOrderOptionalQuestionIds = {
  731136001, // top section: order date, patient, location, physician
  731136003, // Order Type (select all that apply)
  731136004, // Plan of Care
};

/// True for a question that may stay empty when the form is submitted.
bool isOptionalQuestion(int questionId) =>
    physicianOrderOptionalQuestionIds.contains(questionId);
