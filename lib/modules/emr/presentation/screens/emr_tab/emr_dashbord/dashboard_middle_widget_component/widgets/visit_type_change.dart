import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';

import 'recert_window.dart';

final _dateFormat = DateFormat('MM/dd/yyyy');

/// A visit whose type the backend changed when a Recert or Discharge decision
/// was saved: every discipline's last visit starts as a discharge, and Recert
/// turns it into the Recert OASIS, a reassessment or a regular visit
/// (docs/last-visit-recert-dc-backend-spec.md, client call 28 Dec 2026).
class VisitTypeChange {
  const VisitTypeChange({
    required this.newType,
    this.visitId,
    this.discipline = '',
    this.date,
  });

  final int? visitId;

  /// RN, PT, OT or ST, '' when not sent.
  final String discipline;
  final DateTime? date;

  /// The visit type's name as it is now ("Physical Therapy Reassessment").
  final String newType;

  /// "PT visit on 02/04/2027 is now Physical Therapy Reassessment."
  String get label => [
        if (discipline.isEmpty) 'Visit' else '$discipline visit',
        if (date != null) 'on ${_dateFormat.format(date!)}',
        'is now $newType.',
      ].join(' ');

  /// `visitChanges` of a decision's save response (`data` may wrap it, snake
  /// case works too). Empty when the backend sends none, or no new type.
  static List<VisitTypeChange> listFrom(Object? body) {
    Object? pick(Object? map, List<String> keys) {
      if (map is! Map) return null;
      for (final k in keys) {
        if (map[k] != null) return map[k];
      }
      return null;
    }

    const keys = ['visitChanges', 'visit_changes'];
    final raw = pick(body, keys) ?? pick(pick(body, ['data']), keys);
    if (raw is! List) return const [];
    final changes = <VisitTypeChange>[];
    for (final row in raw) {
      final newType = '${pick(row, ['newVisitType', 'new_visit_type']) ?? ''}'.trim();
      if (newType.isEmpty) continue;
      final date = pick(row, ['date', 'visitDate', 'visit_date']);
      changes.add(VisitTypeChange(
        visitId: int.tryParse('${pick(row, ['visitId', 'visit_id']) ?? ''}'),
        discipline: '${pick(row, ['discipline']) ?? ''}'.trim(),
        date: date is String ? ClinicTime.parse(date) : null,
        newType: newType,
      ));
    }
    return changes;
  }
}

/// A decision popup's sentence, and the visits whose type changed under it.
typedef DecisionSavedText = ({String message, List<String> items});

/// What "Marked As Recert" says: who does the Recert OASIS ([plan]) and the
/// other visits the save changed. [recertVisitId] is the Recert OASIS visit
/// the backend answered with; the sentence already names it when it is the
/// clinician's own, so it is not listed again.
DecisionSavedText recertSavedText({
  required String name,
  required RecertPlan? plan,
  List<VisitTypeChange> changes = const [],
  int? recertVisitId,
}) {
  final marked = '$name is marked for recertification.';
  final discipline = plan?.discipline ?? '';
  final date = plan?.date;
  final on = date == null ? '' : ' on ${_dateFormat.format(date)}';
  final who = discipline.isEmpty ? '' : '$discipline ';
  // With changes the list below says what changed.
  final unchanged = changes.isEmpty ? ', so none of your visits change' : '';
  final message = switch (plan?.kind) {
    // No date: that discipline does it but has no visit in the window yet.
    RecertPlanKind.alreadyPlotted => date == null
        ? '$marked $discipline does the Recert OASIS$unchanged.'
        : '$marked $discipline already has the Recert OASIS$on$unchanged.',
    RecertPlanKind.inWindow => plan!.confirmedByServer
        ? '$marked Your ${who}visit$on is now the Recert OASIS.'
        : '$marked Your ${who}visit$on is the last visit in the recert '
            'window, so it is the recert visit.',
    _ => marked,
  };
  final named = plan?.kind == RecertPlanKind.inWindow && recertVisitId != null;
  return (
    message: message,
    items: [
      for (final c in changes)
        if (!named || c.visitId != recertVisitId) c.label,
    ],
  );
}
