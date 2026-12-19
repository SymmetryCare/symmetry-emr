/// Physician Order (form 73): only the Situation, Background, Assessment,
/// Recommendation (S-BAR) text is required to Submit (client, Dec 18, 2026).
/// The top section (filled from the chart), Order Type, Plan of Care and the
/// Verbal / Non-Verbal Order section are optional, so they never block
/// Submit and are not listed under Not Attempted Questions.
const int physicianOrderSbarQuestionId = 731136002;

/// The Physician Order's optional questions, by question_type_id.
const Set<int> physicianOrderOptionalQuestionIds = {
  731136001, // top section: order date, patient, location, physician
  731136003, // Order Type (select all that apply)
  731136004, // Plan of Care
  731136005, // Verbal Order / Non-Verbal Order
};

/// True for a question that may stay empty when the form is submitted.
bool isOptionalQuestion(int questionId) =>
    physicianOrderOptionalQuestionIds.contains(questionId);
