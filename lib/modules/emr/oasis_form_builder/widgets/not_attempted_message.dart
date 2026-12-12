/// What Submit says when questions of the section are not answered: how
/// many, and the first few by title (HTML tags dropped).
String notAttemptedMessage(List<String> titles) {
  final clean = titles
      .map((t) => t.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim())
      .map((t) => t.isEmpty ? 'Untitled question' : t)
      .toList();
  final shown = clean.take(3).join('\n• ');
  final more = clean.length > 3 ? '\n…and ${clean.length - 3} more.' : '';
  final n = clean.length;
  return 'Please answer every question before submitting. '
      '$n ${n == 1 ? 'question is' : 'questions are'} not answered yet '
      '(see Not Attempted Questions):\n• $shown$more';
}
