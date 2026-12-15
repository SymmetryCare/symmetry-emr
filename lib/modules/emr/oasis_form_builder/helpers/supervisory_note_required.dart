import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

/// Skilled Nursing Supervisory Visit (form 76): it is one question with a
/// row per item, so "answered" must be checked row by row. Every row is
/// required except the last one, the follow-up instructions text.
/// Returns the titles of the rows still empty.
List<String> supervisoryNoteMissing(Iterable<QuestionWrapper> questions) => [
      for (final question in questions)
        for (final row in question.subQuestionWrappers)
          if (supervisoryRowMissing(row)) row.subQuestion.title,
    ];

/// A required row of the note that is still empty.
bool supervisoryRowMissing(SubQuestionWrapper row) =>
    !row.isAnswered && !_isOptional(row.subQuestion.title);

bool _isOptional(String title) =>
    title.trim().toLowerCase().startsWith('indicate details of any follow up');
