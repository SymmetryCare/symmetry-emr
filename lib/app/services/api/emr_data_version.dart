import 'package:flutter/foundation.dart';

/// A counter bumped after every change this app saves through the Api (a
/// successful POST, PUT, PATCH or DELETE). Screens kept in memory compare it
/// with the value they loaded at, so a tab you come back to shows its data at
/// once and quietly reloads in the background only when something changed
/// (or when the data is older than the screen's refresh age).
///
/// Same idea as RIS's `RisDataVersion`.
class EmrDataVersion {
  EmrDataVersion._();

  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  static int get value => notifier.value;

  /// Requests that change no data the screens show: marking notifications
  /// read, chat, calls, token refresh.
  static const List<String> _ignored = [
    '/notification',
    '/chat',
    '/call',
    '/auth/',
  ];

  static bool changesData(String method, String path, int? status) {
    if (method.toUpperCase() == 'GET') return false;
    if (status == null || status < 200 || status >= 300) return false;
    return !_ignored.any(path.contains);
  }

  static void bump() => notifier.value++;
}
