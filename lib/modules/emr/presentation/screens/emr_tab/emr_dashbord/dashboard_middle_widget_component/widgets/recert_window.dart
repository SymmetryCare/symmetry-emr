import 'package:flutter/material.dart' show DateUtils;
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

/// Recert/DC Decisions lists a patient once their recert visit is due within
/// this many days (client call 22 Dec 2026, task 1.1.1). The dashboard
/// summary returns them (backend RECERT_LIST_DAYS), decided ones left out.
const int kRecertListDays = 14;

/// Days before the episode end its recert window opens, so the window is the
/// last 5 days of the episode (task 1.1.2; backend RECERT_WINDOW_LEAD_DAYS).
const int kRecertWindowLeadDays = 4;

/// The recert window: the last days of the episode, both ends included.
typedef RecertWindow = ({DateTime from, DateTime to});

/// The recert window from the server's dates, else the last 5 days of the
/// episode ending [episodeEnd]. Null when neither is known.
RecertWindow? recertWindowFor({
  DateTime? windowFrom,
  DateTime? windowTo,
  DateTime? episodeEnd,
}) {
  final to = windowTo ?? episodeEnd;
  final from =
      windowFrom ?? to?.subtract(const Duration(days: kRecertWindowLeadDays));
  if (from == null || to == null) return null;
  return (from: from, to: to);
}

/// How many days before the recert window a visit counts as "near" it: one
/// that can be moved into the window instead of ordering more visits (a visit
/// on Monday when the window opens on Tuesday). Client call 22 Dec 2026.
const int kRecertNearDays = 7;

/// Who does the Recert OASIS when more than one discipline on the case
/// chooses Recert: RN, then PT, then OT, then ST (client call 22 Dec 2026,
/// section 1.1.2). Only one Recert OASIS is done per patient per episode.
///
/// TODO(visit type rules): Jackie's visit type rules confirm the order (she
/// also said "OT, ST" vs "ST, OT" once) and who may do a Recert OASIS.
const List<String> kRecertDisciplineOrder = ['RN', 'PT', 'OT', 'ST'];

/// The discipline group that can do the Recert OASIS for [discipline]: the
/// OASIS discipline it is or works under (an LVN visit is nursing, RN; a
/// PTA's is PT; a COTA's OT; Clinician Type Master). Null for disciplines
/// that never do one (HHA, MSW, RD) or when unknown.
String? recertDisciplineGroup(String? discipline, [ClinicianMaster? master]) {
  final m = master ?? ClinicianMaster.current;
  final d = (discipline ?? '').toUpperCase().replaceAll(RegExp('[^A-Z]'), '');
  final lead = m.leadOf(d == 'SN' ? 'RN' : d);
  return kRecertDisciplineOrder.contains(lead) &&
          (m.rulesOf(lead)?.oasisEligible ?? false)
      ? lead
      : null;
}

/// [discipline]'s place in [kRecertDisciplineOrder] (0 = RN, first); last
/// for disciplines outside it.
int recertRank(String? discipline) {
  final group = recertDisciplineGroup(discipline);
  return group == null
      ? kRecertDisciplineOrder.length
      : kRecertDisciplineOrder.indexOf(group);
}

/// Of the disciplines that chose Recert, the one that does the Recert OASIS
/// (RN, PT, OT, ST order). Null when none of them can do one.
String? recertLeadDiscipline(Iterable<String?> recerting) {
  String? lead;
  for (final d in recerting) {
    final group = recertDisciplineGroup(d);
    if (group == null) continue;
    if (lead == null || recertRank(group) < recertRank(lead)) lead = group;
  }
  return lead;
}

String _norm(String? s) => (s ?? '').trim().toUpperCase();

DateTime? _day(ClinicianCalendarVisitData visit) {
  final start = ClinicTime.parse(visit.visiteDateTimeFrom);
  return start == null ? null : DateUtils.dateOnly(start);
}

/// Of [discipline] when it is known (a visit whose discipline is unknown
/// counts too).
bool _ofDiscipline(ClinicianCalendarVisitData visit, String? discipline) {
  final wanted = _norm(discipline);
  final own = _norm(visit.discipline);
  return wanted.isEmpty || own.isEmpty || own == wanted;
}

/// The latest of [visits] (by start) for which [test] holds.
ClinicianCalendarVisitData? _lastWhere(
  Iterable<ClinicianCalendarVisitData> visits,
  bool Function(ClinicianCalendarVisitData visit, DateTime day) test,
) {
  ClinicianCalendarVisitData? found;
  DateTime? foundDay;
  for (final visit in visits) {
    final day = _day(visit);
    if (day == null || !test(visit, day)) continue;
    if (foundDay == null || !day.isBefore(foundDay)) {
      found = visit;
      foundDay = day;
    }
  }
  return found;
}

/// The visit that becomes the Recert OASIS (task 1.1.4): the LAST visit of
/// [discipline] inside [window], not missed and not done yet. With one visit
/// in the window, that one. Null when there is none: the clinician is then
/// asked to move a visit into the window or to order more visits.
ClinicianCalendarVisitData? visitInRecertWindow(
  Iterable<ClinicianCalendarVisitData> visits,
  RecertWindow window, {
  String? discipline,
}) {
  final first = DateUtils.dateOnly(window.from);
  final last = DateUtils.dateOnly(window.to);
  return _lastWhere(
    visits,
    (visit, day) =>
        visit.isVisitMissed != true &&
        visit.isVisitCompleted != true &&
        !day.isBefore(first) &&
        !day.isAfter(last) &&
        _ofDiscipline(visit, discipline),
  );
}

/// A visit of [discipline] in the [kRecertNearDays] before [window] that can
/// be moved into it (not missed, not done, not before [today]): the latest
/// one. Null when there is none: then there is nothing to move and a
/// Physician Order is needed first (task 1.1.6).
ClinicianCalendarVisitData? visitNearRecertWindow(
  Iterable<ClinicianCalendarVisitData> visits,
  RecertWindow window, {
  String? discipline,
  DateTime? today,
}) {
  final first = DateUtils.dateOnly(window.from);
  final nearFrom = first.subtract(const Duration(days: kRecertNearDays));
  final notBefore = today == null ? null : DateUtils.dateOnly(today);
  return _lastWhere(
    visits,
    (visit, day) =>
        visit.isVisitMissed != true &&
        visit.isVisitCompleted != true &&
        !day.isBefore(nearFrom) &&
        day.isBefore(first) &&
        (notBefore == null || !day.isBefore(notBefore)) &&
        _ofDiscipline(visit, discipline),
  );
}

/// A Recert OASIS another discipline already has in [window] that comes
/// before [discipline] in the RN, PT, OT, ST order (task 1.1.5): then this
/// clinician gets no prompt and none of their visits change. [ownVisitId]
/// (the Recert/DC Decisions row's own visit) is never it. Null when there is
/// none, or only a lower discipline has one (this discipline takes it over).
ClinicianCalendarVisitData? recertOasisPlotted(
  Iterable<ClinicianCalendarVisitData> visits,
  RecertWindow window, {
  String? discipline,
  int? ownVisitId,
}) {
  final first = DateUtils.dateOnly(window.from);
  final last = DateUtils.dateOnly(window.to);
  final ownGroup = recertDisciplineGroup(discipline);
  final ownRank = recertRank(discipline);
  ClinicianCalendarVisitData? found;
  for (final visit in visits) {
    if (visit.isVisitMissed == true || visit.visitId == ownVisitId) continue;
    if (!_isRecertType(visit.visitTypeName)) continue;
    final day = _day(visit);
    if (day == null || day.isBefore(first) || day.isAfter(last)) continue;
    final group = recertDisciplineGroup(visit.discipline);
    if (group == null || group == ownGroup) continue;
    if (recertRank(group) >= ownRank) continue;
    if (found == null || recertRank(group) < recertRank(found.discipline)) {
      found = visit;
    }
  }
  return found;
}

/// A recert visit type ("Recertification", "RN Recert OASIS"), not a
/// reassessment or supervisory one. Same rule as isRecertLabel.
bool _isRecertType(String? visitType) {
  final type = (visitType ?? '').toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  return type.contains('recert') &&
      !type.contains('supervisor') &&
      !type.contains('reassess') &&
      !type.contains('reeval');
}

/// What happens after a clinician saves Recert on a Recert/DC Decisions row.
enum RecertPlanKind {
  /// Another discipline higher in the RN, PT, OT, ST order already has the
  /// Recert OASIS: no prompt, no visit changes (task 1.1.5).
  alreadyPlotted,

  /// This discipline's last visit in the window is the Recert OASIS (1.1.4).
  inWindow,

  /// No visit in the window, but one just before it can be moved in (1.1.5).
  nearWindow,

  /// No visit in or near the window: a Physician Order is needed (1.1.6).
  noVisit,
}

class RecertPlan {
  const RecertPlan(
    this.kind, {
    this.visit,
    this.discipline = '',
    this.date,
    this.confirmedByServer = false,
  });

  final RecertPlanKind kind;

  /// The visit the plan is about: the other discipline's Recert OASIS, the
  /// visit in the window, or the one near it. Null for [RecertPlanKind.noVisit]
  /// and when only the backend knows it.
  final ClinicianCalendarVisitData? visit;

  /// Whose visit: the other discipline for [RecertPlanKind.alreadyPlotted],
  /// else the clinician's own ('' when not known).
  final String discipline;

  /// The visit's day, when known.
  final DateTime? date;

  /// The backend changed the visit type itself (see [RecertOasisInfo]).
  final bool confirmedByServer;
}

/// The plan after Recert is saved, from the patient's [visits] around the
/// window. [discipline] is the clinician's (the row's recert visit's), [today]
/// the clinic's date. With [server] (the backend's answer to the save), the
/// backend's decision wins: it sees every discipline's Recert or Discharge
/// decision, which the frontend cannot.
RecertPlan planRecert(
  Iterable<ClinicianCalendarVisitData> visits,
  RecertWindow window, {
  String? discipline,
  int? ownVisitId,
  DateTime? today,
  RecertOasisInfo? server,
}) {
  final own = (discipline ?? '').trim();
  if (server != null && server.discipline.isNotEmpty) {
    final group = recertDisciplineGroup(server.discipline);
    final mine = recertDisciplineGroup(own);
    final byOther = group != null && mine != null && group != mine;
    return RecertPlan(
      byOther ? RecertPlanKind.alreadyPlotted : RecertPlanKind.inWindow,
      discipline: byOther ? group : (own.isEmpty ? server.discipline : own),
      date: server.date,
      confirmedByServer: server.converted,
    );
  }
  final plotted = recertOasisPlotted(visits, window,
      discipline: own, ownVisitId: ownVisitId);
  if (plotted != null) {
    return RecertPlan(
      RecertPlanKind.alreadyPlotted,
      visit: plotted,
      discipline: recertDisciplineGroup(plotted.discipline) ?? '',
      date: _day(plotted),
    );
  }
  final inside = visitInRecertWindow(visits, window, discipline: own);
  if (inside != null) {
    return RecertPlan(RecertPlanKind.inWindow,
        visit: inside, discipline: own, date: _day(inside));
  }
  final near =
      visitNearRecertWindow(visits, window, discipline: own, today: today);
  if (near != null) {
    return RecertPlan(RecertPlanKind.nearWindow,
        visit: near, discipline: own, date: _day(near));
  }
  return RecertPlan(RecertPlanKind.noVisit, discipline: own);
}

/// The backend's answer to POST /patient-visits/{id}/recert about the Recert
/// OASIS (backend handover docs/recert-backend-handover.md, task B4). Null
/// until the backend sends `recertOasis`: then the frontend works it out from
/// the schedule, see [planRecert].
class RecertOasisInfo {
  const RecertOasisInfo({
    this.visitId,
    this.discipline = '',
    this.date,
    this.converted = false,
  });

  final int? visitId;

  /// RN, PT, OT or ST: who does the Recert OASIS.
  final String discipline;
  final DateTime? date;

  /// True when this save changed the visit type to Recert OASIS; false when
  /// it was already one.
  final bool converted;

  /// From the save response body (`data` may wrap it). Null when the body has
  /// no `recertOasis` / `recert_oasis`, or it is null (no visit in the window).
  static RecertOasisInfo? fromResponse(Object? body) {
    Object? pick(Object? map, List<String> keys) {
      if (map is! Map) return null;
      for (final k in keys) {
        if (map[k] != null) return map[k];
      }
      return null;
    }

    const keys = ['recertOasis', 'recert_oasis'];
    final raw = pick(body, keys) ?? pick(pick(body, ['data']), keys);
    if (raw is! Map) return null;
    final id = pick(raw, ['visitId', 'visit_id']);
    final discipline = pick(raw, ['discipline']);
    final date = pick(raw, ['date', 'visitDate', 'visit_date']);
    return RecertOasisInfo(
      visitId: id is int ? id : int.tryParse('${id ?? ''}'),
      discipline: discipline is String ? discipline.trim() : '',
      date: date is String ? ClinicTime.parse(date) : null,
      converted: pick(raw, ['converted']) == true,
    );
  }
}

/// The S-BAR part of a Physician Order started from the recert prompt: asks
/// the physician for a visit in the recert window so the recertification can
/// be done (client call 22 Dec 2026). [discipline] is RN, PT, ... or empty;
/// [window] the window as shown ("02/01/2027 - 02/05/2027").
String recertVisitNote({
  required String patientName,
  required String discipline,
  required String window,
  String skilledNeed = '',
}) {
  final who = patientName.trim().isEmpty ? 'The patient' : patientName.trim();
  final need = skilledNeed.trim();
  final visit = discipline.trim().isEmpty ? 'visit' : '${discipline.trim()} visit';
  return [
    kRecertVisitNoteHeading,
    '$who is due for recertification'
        '${need.isEmpty ? '' : ' (skilled need: $need)'}. '
        'No $visit is scheduled in the recert window ($window), the last '
        '5 days of the episode.',
    'Requesting 1 additional $visit in the recert window so the '
        'recertification can be completed.',
  ].join('\n');
}

/// The Physician Order form in the clinician's Patient Forms menu, started
/// from the recert prompt to ask for more visits. Null when the menu has none.
int? physicianOrderFormIdIn(NewFormsMenu menu) {
  for (final column in menu.columns) {
    for (final entry in column) {
      final label = entry.label.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
      if (label.contains('physicianorder')) return entry.formId;
    }
  }
  return null;
}

/// Review Schedule in the "No Visit in the Recert Window" prompt opens the
/// patient calendar with this: the window's days are highlighted, a note
/// says what to do, and moving one of the clinician's visits into the window
/// asks to mark Recert with it; on Yes the calendar closes and Recert is
/// saved (client call 22 Dec 2026, 1.1.5).
class RecertMoveTarget {
  const RecertMoveTarget({
    required this.window,
    this.discipline = '',
    this.suggested,
  });

  final RecertWindow window;

  /// The clinician's discipline (RN, PT ...): only its visits count; empty
  /// when not known (any visit counts).
  final String discipline;

  /// The clinician's visit just before the window that can be moved in.
  final ClinicianCalendarVisitData? suggested;

  /// Whether [day] is one of the window's days.
  bool contains(DateTime day) {
    final d = DateUtils.dateOnly(day);
    return !d.isBefore(DateUtils.dateOnly(window.from)) &&
        !d.isAfter(DateUtils.dateOnly(window.to));
  }

  /// Whether [visit] moved to [start] becomes the recert visit: in the
  /// window and of the clinician's discipline.
  bool converts(ClinicianCalendarVisitData visit, DateTime start) =>
      contains(start) && _ofDiscipline(visit, discipline);
}
