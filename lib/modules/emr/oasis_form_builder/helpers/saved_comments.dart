/// The form's comments by question once the [pending] ones (each with its
/// `question_id`) have been saved: each joins its question's list, in order.
Map<int, List<Map<String, dynamic>>> savedCommentsByQuestion(
  Map<int, List<Map<String, dynamic>>> saved,
  List<Map<String, dynamic>> pending,
) {
  final out = {for (final e in saved.entries) e.key: [...e.value]};
  for (final c in pending) {
    final qId = c['question_id'] as int;
    final entry = Map<String, dynamic>.from(c)..remove('question_id');
    out.putIfAbsent(qId, () => []).add(entry);
  }
  return out;
}
