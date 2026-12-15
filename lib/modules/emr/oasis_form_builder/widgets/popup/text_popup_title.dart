/// What the "describe it" popup (TEXTFIELDPOPUP) asks (HTML, as the popup
/// draws its title), for an answer like
/// "Yes" or "No (specify details)". It was opened with no text at all.
///
/// Questions with their own wording are listed in [_byQuestion] (keyed by
/// the question's plain lower-case text); any other gets a prompt built from
/// the question and the answer picked.
String textPopupTitle(String? questionTitle, String? optionLabel) {
  final question = _plain(questionTitle);
  final option = _plain(optionLabel);
  final known = _byQuestion[question.toLowerCase()];
  if (known != null) return known;
  if (question.isEmpty) {
    return option.isEmpty ? 'Please specify details' : '$option: please specify details';
  }
  return option.isEmpty
      ? '$question<br>Please specify details'
      : '$question<br>$option: please specify details';
}

const _byQuestion = <String, String>{
  'any md/er visits/hospitalizations since last visit?':
      'Please describe the MD/ER visits or hospitalizations',
  'any medication changes since last visit?': 'Please describe the medication changes',
  'signs or symptoms or new diagnosis of infection since last visit?':
      'Please describe the signs, symptoms or new diagnosis of infection',
};

String _plain(String? html) => (html ?? '')
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
