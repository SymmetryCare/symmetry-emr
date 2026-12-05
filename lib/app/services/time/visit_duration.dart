import 'package:flutter/material.dart';

/// Default length of a visit / event in EMR time pickers.
///
/// When a start time is picked, the end time is filled with start + this
/// value so the user does not have to pick both (meeting 04/12/2026). The user
/// can still change the end time afterwards.
///
/// TODO(backend): make this an agency setting (30 / 45 / 60 min) once the
/// establishment exposes it.
const Duration kDefaultVisitDuration = Duration(hours: 1);

extension TimeOfDayShift on TimeOfDay {
  /// This time plus [d], wrapping past midnight (11:30 PM + 1h = 12:30 AM).
  TimeOfDay plus(Duration d) {
    final total = (hour * 60 + minute + d.inMinutes) % (24 * 60);
    return TimeOfDay(hour: total ~/ 60, minute: total % 60);
  }

  /// End time to fill in after this start time is picked.
  TimeOfDay get defaultEnd => plus(kDefaultVisitDuration);
}
