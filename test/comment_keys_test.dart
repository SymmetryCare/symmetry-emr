// QA comments (3.2.1): Enter sends the comment; Shift+Enter is a new line.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/comment_keys.dart';

KeyEvent _down(LogicalKeyboardKey k) => KeyDownEvent(
    physicalKey: PhysicalKeyboardKey.enter, logicalKey: k, timeStamp: Duration.zero);

void main() {
  test('Enter (and keypad Enter) sends', () {
    expect(commentKeyAction(_down(LogicalKeyboardKey.enter), shift: false), CommentKey.send);
    expect(commentKeyAction(_down(LogicalKeyboardKey.numpadEnter), shift: false), CommentKey.send);
  });

  test('Shift+Enter is a new line; other keys type', () {
    expect(commentKeyAction(_down(LogicalKeyboardKey.enter), shift: true), CommentKey.ignore);
    expect(commentKeyAction(_down(LogicalKeyboardKey.keyA), shift: false), CommentKey.ignore);
  });

  test('the repeat and release of Enter do not send again', () {
    const up = KeyUpEvent(
        physicalKey: PhysicalKeyboardKey.enter, logicalKey: LogicalKeyboardKey.enter, timeStamp: Duration.zero);
    const repeat = KeyRepeatEvent(
        physicalKey: PhysicalKeyboardKey.enter, logicalKey: LogicalKeyboardKey.enter, timeStamp: Duration.zero);
    expect(commentKeyAction(up, shift: false), CommentKey.swallow);
    expect(commentKeyAction(repeat, shift: false), CommentKey.swallow);
  });
}
