import 'package:flutter/widgets.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';

/// What the EMR sections have loaded, kept in memory for the session
/// (stale-while-revalidate, like RIS's list cache and kept pages).
///
/// A section seeds its state from [peek] when it is built, so it shows its
/// last data straight away with no skeleton, and asks [needsRefresh] whether
/// to reload it quietly in the background. Only the very first load of a
/// section (nothing cached) shows a skeleton.
class EmrDataCache {
  EmrDataCache._();

  static final Map<String, _Entry> _entries = {};

  /// How long data counts as fresh when a tab is shown again.
  static const Duration freshFor = Duration(seconds: 60);

  /// The data cached under [key], whatever its age.
  static T? peek<T>(String key) {
    final value = _entries[key]?.value;
    return value is T ? value : null;
  }

  static void put<T>(String key, T value) {
    _entries[key] = _Entry(value, DateTime.now(), EmrDataVersion.value);
  }

  /// True when nothing is cached under [key], it is older than [maxAge], or
  /// something was saved through the Api since it was loaded.
  static bool needsRefresh(String key, {Duration maxAge = freshFor}) {
    final e = _entries[key];
    if (e == null) return true;
    return e.version != EmrDataVersion.value || DateTime.now().difference(e.at) > maxAge;
  }

  static void remove(String key) => _entries.remove(key);

  /// Drops everything (sign-out: the data belongs to one user).
  static void clear() => _entries.clear();
}

class _Entry {
  final Object? value;
  final DateTime at;
  final int version;
  _Entry(this.value, this.at, this.version);
}

/// The main tab on screen (0 Dashboard, 1 Calendar, 2 Patients, 3
/// Timesheet), so a tab that was kept in memory can refresh itself quietly
/// when it is shown again.
class EmrActiveTab {
  EmrActiveTab._();

  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);
}

/// For a State of a main tab: calls [onTabShown] each time that tab becomes
/// the one on screen (not on the first build, which loads on its own).
mixin EmrTabShown<T extends StatefulWidget> on State<T> {
  /// Index of this tab in the main tab bar.
  int get tabIndex;

  /// The tab was switched back to. Reload quietly (no skeleton) if stale.
  void onTabShown();

  bool _wasActive = false;

  @override
  void initState() {
    super.initState();
    _wasActive = EmrActiveTab.notifier.value == tabIndex;
    EmrActiveTab.notifier.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final active = EmrActiveTab.notifier.value == tabIndex;
    if (active && !_wasActive && mounted) onTabShown();
    _wasActive = active;
  }

  @override
  void dispose() {
    EmrActiveTab.notifier.removeListener(_onTabChanged);
    super.dispose();
  }
}
