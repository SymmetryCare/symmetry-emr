import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// A question title as the person reads it: HTML tags and &nbsp; dropped.
String cleanQuestionTitle(String title) {
  final t = title.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim();
  return t.isEmpty ? 'Untitled question' : t;
}

/// The sentence above the list of unanswered questions.
String notAttemptedMessage(int count) =>
    'Please answer ${count == 1 ? 'this question' : 'these $count questions'} '
    'before submitting:';

/// What Submit shows when questions are not answered: an amber "Answer all
/// questions" popup listing every one by title. It stays open until OK, so
/// the list can be read.
Future<void> showNotAttemptedPopup(BuildContext context, List<String> titles) {
  return showDialog(
    context: context,
    builder: (_) => StatusPopup(
      kind: StatusKind.warning,
      title: 'Answer all questions',
      message: notAttemptedMessage(titles.length),
      items: titles.map(cleanQuestionTitle).toList(),
      autoClose: Duration.zero,
    ),
  );
}
