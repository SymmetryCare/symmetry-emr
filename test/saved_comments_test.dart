import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/saved_comments.dart';

void main() {
  test('a sent comment joins its question once saved, without question_id', () {
    final saved = {
      5: [
        {'comment': 'old', 'index': 0},
      ],
    };
    final out = savedCommentsByQuestion(saved, [
      {'question_id': 5, 'comment': 'new', 'index': 1},
      {'question_id': 9, 'comment': 'other', 'index': 0},
    ]);
    expect(out[5]!.map((c) => c['comment']), ['old', 'new']);
    expect(out[9]!.single['comment'], 'other');
    expect(out[5]!.last.containsKey('question_id'), isFalse);
    // The original map is left as it was.
    expect(saved[5]!.length, 1);
  });
}
