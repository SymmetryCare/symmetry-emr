import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';

/// For a screen that stays open on one record (Visit Details): calls
/// [onQuietRefresh] after a change saved in this app, and every
/// [quietRefreshEvery] for changes made elsewhere. One visit's change can
/// change another's type on the server (the Discharge OASIS moves to whoever
/// is last, client call 28 Dec 2026), so an open visit cannot rely on what it
/// loaded first. Reload without a loader and keep the old data on failure.
mixin EmrQuietRefresh<T extends StatefulWidget> on State<T> {
  static const Duration quietRefreshEvery = Duration(seconds: 30);

  Future<void> onQuietRefresh();

  Timer? _quietPoll;
  Timer? _quietDebounce;
  bool _quietRunning = false;

  @override
  void initState() {
    super.initState();
    EmrDataVersion.notifier.addListener(_onDataChanged);
    _quietPoll = Timer.periodic(quietRefreshEvery, (_) {
      if (!_quietRunning) _refresh();
    });
  }

  @override
  void dispose() {
    _quietPoll?.cancel();
    _quietDebounce?.cancel();
    EmrDataVersion.notifier.removeListener(_onDataChanged);
    super.dispose();
  }

  // Several saves in a row make one reload.
  void _onDataChanged() {
    _quietDebounce?.cancel();
    _quietDebounce = Timer(const Duration(milliseconds: 400), _refresh);
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    if (_quietRunning) {
      // That load may have started before this change was saved: once more.
      _onDataChanged();
      return;
    }
    _quietRunning = true;
    try {
      await onQuietRefresh();
    } finally {
      _quietRunning = false;
    }
  }
}

/// The note line of Visit Details: the visit's real type ("RN: Discharge"),
/// so a type the server changed shows. "RN Visit Note" when the server sends
/// no type. A type that names the discipline is shown as it is.
String visitTypeLabel(String visitType, String discipline) {
  final type = visitType.trim();
  final who = discipline.trim();
  if (type.isEmpty) return '$who Visit Note'.trim();
  final named = who.isEmpty ||
      who == '--' ||
      who == 'Therapist' || // the screens' word for "no clinician yet"
      type.toUpperCase().split(RegExp('[^A-Z]+')).contains(who.toUpperCase()) ||
      RegExp('nursing|therapy|social|dietic|aide', caseSensitive: false)
          .hasMatch(type);
  return named ? type : '$who: $type';
}
