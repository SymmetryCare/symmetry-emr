import 'dart:async';

import 'package:flutter/foundation.dart';

/// Where the open form's autosave is, for the "Saved 10:42 AM" line.
enum AutosaveStatus { idle, saving, saved, failed }

/// Task 4.1: saves an open, editable form on its own, as a draft, a moment
/// after the user stops changing it (Jackie, 24 Dec: on any change, even one
/// letter; 30 seconds was only an example). Nothing is reloaded, so the
/// cursor stays where it is.
///
/// Every [tick] it reads the answers not saved yet ([unsavedAnswers], null
/// when everything is saved). Once they have stayed the same for [quiet],
/// it calls [save]. A failed save is tried again when the answers change, or
/// after [retryAfter].
///
/// [flush] saves at once what is not saved yet (Back, another page).
class FormAutosave extends ChangeNotifier {
  FormAutosave({
    required this.unsavedAnswers,
    required this.save,
    this.quiet = const Duration(seconds: 2),
    this.tick = const Duration(seconds: 1),
    this.retryAfter = const Duration(seconds: 20),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// The answers as text when some are not saved, else null.
  final String? Function() unsavedAnswers;

  /// Saves the draft; null once saved, else the message to show.
  final Future<String?> Function() save;

  final Duration quiet;
  final Duration tick;
  final Duration retryAfter;
  final DateTime Function() _now;

  Timer? _timer;
  String? _seen;
  DateTime? _changedAt;
  String? _failedAnswers;
  DateTime? _failedAt;
  Future<bool>? _running;
  bool _disposed = false;

  AutosaveStatus status = AutosaveStatus.idle;

  /// When the last save went through.
  DateTime? savedAt;

  /// Why the last save failed (status [AutosaveStatus.failed]).
  String? error;

  bool get isSaving => _running != null;

  /// Starts watching (no-op when already started).
  void start() => _timer ??= Timer.periodic(tick, (_) => check());

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// One look at the answers; saves once they have been quiet long enough.
  Future<void> check() async {
    if (_running != null) return;
    final answers = unsavedAnswers();
    if (answers == null) {
      _seen = null;
      _changedAt = null;
      return;
    }
    final now = _now();
    if (answers != _seen) {
      _seen = answers;
      _changedAt = now;
      return;
    }
    if (now.difference(_changedAt!) < quiet) return;
    if (answers == _failedAnswers && _failedAt != null && now.difference(_failedAt!) < retryAfter) return;
    await _save(answers);
  }

  /// Saves now whatever is not saved yet; true when nothing is left unsaved.
  Future<bool> flush() async {
    final running = _running;
    if (running != null) await running;
    final answers = unsavedAnswers();
    if (answers == null) return true;
    return _save(answers);
  }

  Future<bool> _save(String answers) {
    final run = _doSave(answers);
    _running = run;
    return run.whenComplete(() => _running = null);
  }

  Future<bool> _doSave(String answers) async {
    _set(AutosaveStatus.saving);
    String? problem;
    try {
      problem = await save();
    } catch (e) {
      problem = 'The form could not be saved. Check your connection.';
    }
    if (problem == null) {
      savedAt = _now();
      error = null;
      _failedAnswers = null;
      _failedAt = null;
      _set(AutosaveStatus.saved);
      return true;
    }
    error = problem;
    _failedAnswers = answers;
    _failedAt = _now();
    _set(AutosaveStatus.failed);
    return false;
  }

  void _set(AutosaveStatus s) {
    status = s;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}

/// The line next to Save: "Saving…", "Saved 10:42 AM" or why it failed.
String autosaveLabel(AutosaveStatus status, {DateTime? savedAt, String? error}) => switch (status) {
      AutosaveStatus.idle => '',
      AutosaveStatus.saving => 'Saving…',
      AutosaveStatus.saved => savedAt == null ? 'Saved' : 'Saved ${_clock(savedAt)}',
      AutosaveStatus.failed => 'Not saved: ${error ?? 'please try again'}',
    };

/// "10:42 AM".
String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}
