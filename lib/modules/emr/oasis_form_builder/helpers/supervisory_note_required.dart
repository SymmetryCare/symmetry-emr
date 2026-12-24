import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

/// Form id of the Skilled Nursing Supervisory Visit note.
const int supervisoryNoteFormId = 76;

/// The Supervisory Visits and their headings: the nurse's (76), the
/// therapists' (77-79) and the HHA Supervisory Assessment (80, any of them
/// supervising an aide). Same questions, same layout and required rows.
const Map<int, String> supervisoryFormTitles = {
  76: 'Skilled Nursing Supervisory Visit',
  77: 'Physical Therapy Supervisory Visit',
  78: 'Occupational Therapy Supervisory Visit',
  79: 'Speech Therapy Supervisory Visit',
  80: 'HHA Supervisory Assessment',
};

/// True for any of the Supervisory Visits.
bool isSupervisoryForm(int? formId) =>
    supervisoryFormTitles.containsKey(formId);

/// Its heading and side-menu name (Figma). The backend's copy of form 76
/// still calls it "Supervisory Note" with a "Supervision" section, so a
/// note opened from the patient chart showed those names; the form screen
/// uses this one instead.
const String supervisoryNoteTitle = 'Skilled Nursing Supervisory Visit';

/// The backend's form 76 still starts with a "This page is not applicable"
/// box, which the Figma does not have. Dropped when the form loads.
/// TODO(backend): remove question 761146001 from form 76.
bool isSupervisoryNotApplicableBox(QuestionDataModel q) =>
    q.id == 761146001 ||
    (q.answerType == AnswerType.checkbox &&
        (q.options ?? const []).any(
            (o) => o.label.toLowerCase().contains('page is not applicable')));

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
