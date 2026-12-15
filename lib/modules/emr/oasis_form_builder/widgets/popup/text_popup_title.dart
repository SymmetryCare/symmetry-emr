/// What the "describe it" popup (TEXTFIELDPOPUP) asks (HTML, as the popup
/// draws its title), for an answer like
/// "Yes" or "No (specify details)". It was opened with no text at all.
///
/// Questions with their own wording are found by [_ownPrompt]; any other
/// gets a prompt built from the question and the answer picked.
String textPopupTitle(String? questionTitle, String? optionLabel) {
  final question = _plain(questionTitle);
  final option = _plain(optionLabel);
  final known = _ownPrompt(question.toLowerCase());
  if (known != null) return known;
  if (question.isEmpty) {
    return option.isEmpty ? 'Please specify details' : '$option: please specify details';
  }
  return option.isEmpty
      ? '$question<br>Please specify details'
      : '$question<br>$option: please specify details';
}

/// The "since last visit" history questions, by their key words: forms word
/// them a little differently ("hospitalization" / "hospitalizations",
/// "Sign" / "Signs or symptoms").
String? _ownPrompt(String question) {
  if (!question.contains('since last visit')) return null;
  if (question.contains('medication change')) return 'Please describe the medication changes';
  if (question.contains('md/er') || question.contains('hospitali')) {
    return 'Please describe the MD/ER visits or hospitalizations';
  }
  if (question.contains('infection')) {
    return 'Please describe the signs, symptoms or new diagnosis of infection';
  }
  return null;
}

String _plain(String? html) => (html ?? '')
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
