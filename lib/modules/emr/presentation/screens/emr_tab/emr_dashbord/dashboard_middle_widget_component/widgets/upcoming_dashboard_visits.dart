import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';

import 'dashboard_summary_model.dart';

enum UpcomingVisitKind {
  reassessment,
  supervisory;

  static UpcomingVisitKind? fromLabel(String label) {
    final type = label.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    if (type.contains('supervisor')) return supervisory;
    if (type.contains('reassess') || type.contains('reeval')) {
      return reassessment;
    }
    return null;
  }
}

/// The popup lists (and the card counts) what is due in the next 7 days, from
/// today on; a completed visit drops off. Matches the backend's
/// RECERT_WINDOW_DAYS for the dashboard summary.
const int kUpcomingWindowDays = 7;

/// A recert visit type ("Recertification", "RN Recert", ...), not a
/// reassessment or supervisory visit.
bool isRecertLabel(String visitType) =>
    UpcomingVisitKind.fromLabel(visitType) == null &&
    visitType.toLowerCase().replaceAll(RegExp('[^a-z]'), '').contains('recert');

/// A discipline's discharge visit ("Physical Therapy Discharge Visit Note").
bool isDischargeLabel(String visitType) =>
    UpcomingVisitKind.fromLabel(visitType) == null &&
    visitType.toLowerCase().contains('discharge');

/// A Recert/DC Decisions row of the summary: the patient's last visit, which
/// is a discharge until Recert is chosen (client call 28 Dec 2026), or an
/// older recert visit. Or the server says so itself (needsDecision).
bool isRecertDecision(SummaryVisit visit) =>
    visit.needsDecision ||
    isRecertLabel(visit.visitType) || isDischargeLabel(visit.visitType);

/// How many each tab of the "Recerts, Reassessments, Supervisory Visits"
/// popup lists in the next [kUpcomingWindowDays] days (Supervisory before it
/// splits a patient into one row per supervised clinician): the card's "#/#/#".
({int recerts, int reassessments, int supervisory}) recertTabCounts(
  List<SummaryVisit> summary,
  UpcomingDashboardVisits calendar,
) =>
    (
      recerts: calendar.recertRows(summary).length,
      reassessments:
          calendar.patientRows(UpcomingVisitKind.reassessment, summary).length,
      supervisory:
          calendar.patientRows(UpcomingVisitKind.supervisory, summary).length,
    );

/// The clinician's own calendar plus the team reassessments (PT / OT / ST
/// visits of a nurse's patients) not already on it.
List<ClinicianCalendarVisitData> withTeamVisits(
  List<ClinicianCalendarVisitData> own,
  List<ClinicianCalendarVisitData>? team,
) {
  final ids = {for (final v in own) v.visitId};
  return [
    ...own,
    for (final v in team ?? const <ClinicianCalendarVisitData>[])
      if (ids.add(v.visitId)) v,
  ];
}

class UpcomingVisitRow {
  const UpcomingVisitRow({required this.patientRecord, this.visit});

  final SummaryVisit patientRecord;
  final SummaryVisit? visit;
}

/// Combines the dashboard's upcoming visits with scheduled and completed visits
/// visible on the clinician's Calendar.
class UpcomingDashboardVisits {
  UpcomingDashboardVisits(List<ClinicianCalendarVisitData> visits, this.today) {
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final windowEnd = DateTime(today.year, today.month, today.day + kUpcomingWindowDays);
    for (final visit in visits) {
      final id = visit.visitId;
      final patientId = visit.patientId;
      final kind = UpcomingVisitKind.fromLabel(visit.visitTypeName ?? '');
      final date = ClinicTime.parse(visit.visiteDateTimeFrom);
      // Recert and discharge visits: Recert/DC Decisions lists the dashboard
      // summary's alone (14 days, decided ones left out). Kept only to look
      // visits up.
      if ((isRecertLabel(visit.visitTypeName ?? '') ||
              isDischargeLabel(visit.visitTypeName ?? '')) &&
          id != null &&
          id > 0 &&
          patientId != null &&
          patientId > 0 &&
          date != null) {
        _byId[id] = visit;
        continue;
      }
      if (id == null ||
          id <= 0 ||
          patientId == null ||
          patientId <= 0 ||
          kind == null ||
          date == null) {
        continue;
      }
      final key = (kind, patientId);
      _byId[id] = visit;
      if (visit.isVisitMissed == true) continue;
      if (visit.isVisitCompleted == true) {
        final last = _lastCompleted[key];
        if (date.isBefore(tomorrow) && (last == null || date.isAfter(last))) {
          _lastCompleted[key] = date;
        }
      } else if (!date.isBefore(today)) {
        final nearest = _nextScheduled[key];
        if (nearest == null || date.isBefore(nearest)) {
          _nextScheduled[key] = date;
        }
        // Listed only when due in the window; Closest Scheduled looks further.
        if (!date.isBefore(windowEnd)) continue;
        _upcoming.putIfAbsent(kind, () => []).add(SummaryVisit(
              visitId: id,
              patientId: patientId,
              patientName: visit.patientName ?? '',
              mrn: '',
              imgUrl: visit.patientImgUrl ?? '',
              visitType: visit.visitTypeName ?? '',
              from: date,
              to: ClinicTime.parse(visit.visitDateTimeTo),
              dueAt: null,
            ));
      }
    }
  }

  final DateTime today;

  /// The calendar visit with this id (null when it is not on the calendar).
  ClinicianCalendarVisitData? visit(int visitId) => _byId[visitId];

  DateTime get _windowEnd => DateTime(today.year, today.month, today.day + kUpcomingWindowDays);
  final _byId = <int, ClinicianCalendarVisitData>{};
  final _lastCompleted = <(UpcomingVisitKind, int), DateTime>{};
  final _nextScheduled = <(UpcomingVisitKind, int), DateTime>{};
  final _upcoming = <UpcomingVisitKind, List<SummaryVisit>>{};

  /// Recert/DC Decisions: the dashboard summary's recerts, a patient once.
  /// The summary covers 14 days and leaves out recerts a discipline already
  /// decided (backend B1/B2), so calendar visits are not added: a visit the
  /// Recert decision turned into the Recert OASIS would list the patient again.
  List<SummaryVisit> recertRows(List<SummaryVisit> summary) {
    final ids = <int>{};
    final patients = <int>{};
    return [
      for (final visit in summary.where(isRecertDecision))
        if ((visit.visitId <= 0 || ids.add(visit.visitId)) &&
            (visit.patientId <= 0 || patients.add(visit.patientId)))
          visit,
    ];
  }

  List<SummaryVisit> rows(UpcomingVisitKind kind, List<SummaryVisit> summary) {
    final knownIds = <int>{};
    final dashboard = summary.where((visit) {
      if (UpcomingVisitKind.fromLabel(visit.visitType) != kind) return false;
      final calendar = _byId[visit.visitId];
      if (calendar?.isVisitCompleted == true ||
          calendar?.isVisitMissed == true) {
        return false;
      }
      final scheduled = _scheduledDate(visit);
      return (scheduled == null || (!scheduled.isBefore(today) && scheduled.isBefore(_windowEnd))) &&
          (visit.visitId <= 0 || knownIds.add(visit.visitId));
    }).toList();
    return [
      ...dashboard,
      for (final visit in _upcoming[kind] ?? const <SummaryVisit>[])
        if (knownIds.add(visit.visitId)) visit,
    ]..sort((a, b) {
        final left = _scheduledDate(a);
        final right = _scheduledDate(b);
        if (left == null) return right == null ? 0 : 1;
        return right == null ? -1 : left.compareTo(right);
      });
  }

  List<UpcomingVisitRow> patientRows(
    UpcomingVisitKind kind,
    List<SummaryVisit> summary,
  ) {
    final recertPatients = <int, SummaryVisit>{};
    for (final visit in summary.where(isRecertDecision)) {
      if (visit.patientId > 0) {
        recertPatients.putIfAbsent(visit.patientId, () => visit);
      }
    }

    // Only the tab's own visits: a recert patient with no reassessment /
    // supervisory visit due is not listed here (it is on the Recerts tab).
    // A patient is supervised once: two supervisory visits due the same week
    // list (and count) the closest one only.
    final supervised = <int>{};
    return [
      for (final visit in rows(kind, summary))
        if (kind != UpcomingVisitKind.supervisory ||
            visit.patientId <= 0 ||
            supervised.add(visit.patientId))
        UpcomingVisitRow(
          patientRecord: recertPatients[visit.patientId] ?? visit,
          visit: visit,
        ),
    ];
  }

  DateTime? lastCompleted(UpcomingVisitKind kind, SummaryVisit visit) =>
      _lastCompleted[(kind, visit.patientId)];

  DateTime? closestScheduled(UpcomingVisitKind kind, SummaryVisit visit) =>
      _scheduledDate(visit) ?? _nextScheduled[(kind, visit.patientId)];

  String? diagnosis(SummaryVisit visit) =>
      _byId[visit.visitId]?.primaryDiagnosis;

  /// The assigned clinician's discipline for this visit (RN, PT, PTA, ...).
  String? discipline(SummaryVisit visit) => _byId[visit.visitId]?.discipline;

  DateTime? _scheduledDate(SummaryVisit visit) =>
      ClinicTime.parse(_byId[visit.visitId]?.visiteDateTimeFrom) ?? visit.from;
}
