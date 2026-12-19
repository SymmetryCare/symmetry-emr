import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/generate_options.dart';

/// The Supervisory Visits, one per supervising discipline: Skilled Nursing
/// (form 76, the RN's), Physical, Occupational and Speech Therapy (77-79).
/// All four ask the same questions; only "Supervisory visit for" lists that
/// discipline's assistants.
class FormDataSupervisoryNote {
  static Map<int, Map<String,dynamic>> drawerItems = {
    38: supervision,
  };
  static Map<int, Map<String, dynamic>> ptDrawerItems = {
    38: supervisionFor(
        formId: 77,
        subFormId: 1147,
        title: 'Physical Therapy Supervisory Visit',
        assistants: ['PTA', 'HHA']),
  };
  static Map<int, Map<String, dynamic>> otDrawerItems = {
    38: supervisionFor(
        formId: 78,
        subFormId: 1148,
        title: 'Occupational Therapy Supervisory Visit',
        assistants: ['COTA', 'HHA']),
  };
  static Map<int, Map<String, dynamic>> stDrawerItems = {
    38: supervisionFor(
        formId: 79,
        subFormId: 1149,
        title: 'Speech Therapy Supervisory Visit',
        assistants: ['HHA']),
  };

  static Map<String, dynamic> supervision = supervisionFor(
      formId: 76,
      subFormId: 1146,
      title: 'Skilled Nursing Supervisory Visit',
      assistants: ['LVN', 'HHA']);

  /// One supervisory form; its question id is 0<formId><subFormId>002
  /// (761146002 for form 76), drawn by Question761146002.
  static Map<String, dynamic> supervisionFor({
    required int formId,
    required int subFormId,
    required String title,
    required List<String> assistants,
  }) => {
    // Same as the title, so the form shows one heading (Figma).
    "template_name": title,
    "cols": 1,
    "title": title,
    "formId": formId,
    "subFormId": subFormId,
    'questions': [
      // No "This page is not applicable" box: this is a standalone note, and
      // the Figma (Skilled Nursing Supervisory Visit) has none.
      {
        "question_type_id": formId * 10000000 + subFormId * 1000 + 2,
        "dynamic_type": false,
        "type": "STATIC",
        "question_type": "COMPREHENSIVE",
        "questions": [
          {
            'question_id': 1,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Supervisory visit for:",
            // A nurse supervises an LVN or a home health aide (Figma); a
            // PT a PTA or an aide, an OT a COTA or an aide, an ST an aide.
            "options": generateOptions(assistants),
          },
          {
            'question_id': 2,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Present on this visit?",
            "options": generateOptions(
              ['No', 'Yes'],
            ),
          },
          {
            'question_id': 3,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Patient/caregiver satisfied with care?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 4,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Establishes good interpersonal relationships?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 5,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Demonstrating competency with assigned tasks?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 6,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Following care plan?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 7,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Following infection control policies procedures?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 8,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Reports changes in patient’s condition to supervisor?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 9,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Honors patient's rights?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 10,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Patient’s needs being met with current care plan?",
            "options": generateOptions(['Yes', 'No (specify details)'],
                textFieldPopup: [1]),
          },
          {
            'question_id': 11,
            "type": "RADIO",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Patient/caregiver agree with changes to care plan?",
            "options": generateOptions(
              ['Yes', 'No', 'NA, no changes to plan'],
            ),
          },
          {
            'question_id': 12,
            "type": "TEXTFIELD",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title":
            "Indicate details of any follow up actions and additional instructions given to caregiver as applicable",
            "options": generateOptions(
              [''],
            ),
          },
          // Must stay last: the shared layout (Question140436002) draws the
          // rows by position and puts row 12, Name, in the right-hand column
          // beside "Supervisory visit for", as in the Figma. Moving it shifts
          // every row into the wrong widget.
          {
            'question_id': 13,
            "type": "TEXTFIELD",
            "options_alignment": "HORIZONTAL",
            "scroll_axis": "HORIZONTAL",
            "title": "Name",
            "options": generateOptions(
              [''],
            ),
          },
        ]
      }
    ]
  };
}
