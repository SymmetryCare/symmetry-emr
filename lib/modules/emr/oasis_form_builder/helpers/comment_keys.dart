import 'package:flutter/services.dart';

/// What a key does in the QA comment box: Enter sends the comment (the form
/// then saves it, like Save); Shift+Enter is a new line.
enum CommentKey { send, swallow, ignore }

CommentKey commentKeyAction(KeyEvent event, {required bool shift}) {
  final enter = event.logicalKey == LogicalKeyboardKey.enter ||
      event.logicalKey == LogicalKeyboardKey.numpadEnter;
  if (!enter || shift) return CommentKey.ignore;
  // Only the key press sends; its repeat and release are swallowed so the
  // box gets no new line.
  return event is KeyDownEvent ? CommentKey.send : CommentKey.swallow;
}
