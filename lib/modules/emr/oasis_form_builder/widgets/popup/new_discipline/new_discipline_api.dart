// "Add a New Discipline" on the server.
//
// Read:
//   patient            GET /patient-form/... (the Physician Order's patient)
//   care team          GET /discipline/patient/{ptId}
//   frequencies        GET /plan-of-care/patient/{ptId}/frequencies
//   disciplines        GET /employee-types/GetClinicianType
//   current episode    GET /episodes/patient/{ptId}/chart-dropdown
//   visits             GET patient calendar (getPatientCalendarVisits)
//   reschedule reasons GET (getRescheduleReasonList)
// Write:
//   moved visit        PATCH /patient-visits/{id}/move
//   cancelled visit    PATCH /patient-visits/{id}/cancel                (new)
//   new disciplines    POST  /discipline/patient/{ptId}/add-with-visits (new)
//
// The two (new) routes are specified in
// backend-issue-physician-order-new-discipline.md (folder above the repo).
// While the server answers 404 "Cannot POST ..." for them, the new
// disciplines and planned visits stay in the Physician Order's text
// (NewDisciplineOrder.summary) and cancelling is reported as unavailable.

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_miss_visit_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/refferals_manager/refferals_patient_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/refferals/patient_refferal_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';

import '../lupa_load.dart';
import 'new_discipline_data.dart';

class ApiNewDisciplineSource implements NewDisciplineSource {
  ApiNewDisciplineSource(this.patientFormId);

  /// The Physician Order (patient form) the option is on.
  final int patientFormId;

  /// The reschedule reasons, loaded once.
  List<MoveReason>? _reasons;

  @override
  Future<NewDisciplineSetup> loadSetup(BuildContext context) async {
    if (patientFormId <= 0) {
      throw 'Save the Physician Order first, then add the discipline.';
    }
    int patientId = 0;
    try {
      final form = await getPatientFormByPatientID(context, patientFormId: patientFormId);
      patientId = form.patientId;
    } catch (_) {}
    if (patientId <= 0) throw "This order's patient could not be found.";
    if (!context.mounted) throw 'Closed.';

    // All four at once.
    final teamF = _careTeam(context, patientId);
    final frequenciesF = _frequencies(context, patientId);
    final typesF = getEmployeeClinicalInReffreals(context: context);
    final episodesF = getEpisodeChartDropdown(context, patientId);
    final team = await teamF;
    final frequencies = await frequenciesF;
    final types = await typesF;
    final episodes = await episodesF;

    final options = <DisciplineOption>[
      for (final t in types)
        if (t.abbreviation.trim().isNotEmpty)
          DisciplineOption(
            id: t.emptypeId,
            code: t.abbreviation.trim(),
            name: t.empType.trim(),
          ),
    ];
    for (final t in types) {
      rememberDisciplineColor(t.abbreviation.trim(), t.color);
    }
    if (options.isEmpty) throw 'The list of disciplines could not be loaded.';

    final current = episodeInEffect(episodes);
    final from = parseServerDate(current?.episodeFrom);
    if (from == null) throw 'This patient has no episode to schedule in.';
    final to = parseServerDate(current?.episodeTo);

    if (!context.mounted) throw 'Closed.';
    final lupa = await loadLupaOf(context, patientId, current);

    return NewDisciplineSetup(
      patientId: patientId,
      careTeam: [
        for (final r in team)
          ExistingDiscipline(r.code, r.clinician,
              frequencyLabel(r.code, frequencies[r.code] ?? ''),
              imgUrl: r.imgUrl),
      ],
      options: options,
      episode: OrderEpisode(from, to),
      lupa: lupa,
    );
  }

  @override
  Future<List<OrderVisit>> loadVisits(
      BuildContext context, NewDisciplineSetup setup) async {
    final rows = await getPatientCalendarVisits(
      context: context,
      patientId: setup.patientId,
      dateFrom: ClinicTime.ymd(setup.episode.start),
      dateTo: ClinicTime.ymd(setup.episode.end),
    );
    if (rows == null) throw "The patient's visits could not be loaded.";
    final visits = <OrderVisit>[];
    for (final v in rows) {
      final from = ClinicTime.parse(v.visiteDateTimeFrom);
      final id = v.visitId ?? 0;
      if (from == null || id <= 0) continue;
      final to = ClinicTime.parse(v.visitDateTimeTo) ?? from.add(const Duration(hours: 1));
      final code = (v.discipline ?? '').trim();
      rememberDisciplineColor(code, v.disciplineColor);
      final who = (v.patientName ?? '').trim();
      final completed = v.isVisitCompleted == true;
      final missed = v.isVisitMissed == true;
      visits.add(OrderVisit(
        id: id,
        serverId: id,
        date: dayOnly(from),
        start: TimeOfDay(hour: from.hour, minute: from.minute),
        end: TimeOfDay(hour: to.hour, minute: to.minute),
        discipline: code.isEmpty ? '-' : code,
        clinician: who == 'Unassigned' ? '' : who,
        locked: completed || missed || v.canMove == false,
        status: completed ? 'Completed' : (missed ? 'Missed' : ''),
      ));
    }
    return visits;
  }

  @override
  Future<String?> moveVisit(BuildContext context, OrderVisit visit,
          {int? reasonId}) =>
      moveVisitOnServer(context, visit, reasonId: reasonId);

  @override
  Future<ServerCallResult> cancelVisit(BuildContext context, OrderVisit visit,
      {int? reasonId}) async {
    final id = visit.serverId;
    if (id == null) return const ServerCallResult.ok(); // only planned here
    try {
      final r = await Api(context).patch(
        path: NewDisciplineRepo.cancelVisit(visitId: id),
        data: {
          'patientFormId': patientFormId,
          if (reasonId != null) 'reasonId': reasonId,
        },
      );
      final code = r.statusCode ?? 0;
      if (code >= 200 && code < 300) return const ServerCallResult.ok();
      if (isMissingRoute(code, r.data)) {
        return const ServerCallResult.notAvailable(
            "Cancelling visits isn't available on the server yet.");
      }
      final message = friendlyStatusError(code, r.data);
      // Cancelled already (by someone else): what the user wanted.
      if (code == 409 && message.toLowerCase().contains('already cancel')) {
        return const ServerCallResult.ok();
      }
      return ServerCallResult.failed(message);
    } catch (e) {
      return ServerCallResult.failed(friendlyApiError(e));
    }
  }

  @override
  Future<AddWithVisitsResult> addDisciplinesWithVisits(BuildContext context,
      NewDisciplineSetup setup, List<String> added, List<OrderVisit> planned) async {
    final request = addWithVisitsRequest(
      patientFormId: patientFormId,
      setup: setup,
      added: added,
      planned: planned,
    );
    try {
      final r = await Api(context).post(
        path: NewDisciplineRepo.addWithVisits(ptId: setup.patientId),
        data: request.body,
      );
      final code = r.statusCode ?? 0;
      debugPrint('[NEW-DISCIPLINE] add-with-visits $code');
      if (code >= 200 && code < 300) {
        return AddWithVisitsResult.ok(waitingForSignature: waitingForSignatureCount(r.data));
      }
      if (isMissingRoute(code, r.data)) {
        return const AddWithVisitsResult.notAvailable(
            "The server can't schedule these visits yet.");
      }
      final errors = addWithVisitsErrors(r.data, request.localIds);
      return AddWithVisitsResult.failed(
        friendlyStatusError(code, r.data),
        visitErrors: errors.byVisit,
        otherErrors: errors.other,
      );
    } catch (e) {
      return AddWithVisitsResult.failed(friendlyApiError(e));
    }
  }

  @override
  Future<List<MoveReason>> loadReasons(BuildContext context) async {
    if (_reasons != null) return _reasons!;
    try {
      _reasons = [
        for (final r in await getRescheduleReasonList(context))
          (id: r.rescheduleReasonId, label: r.reason),
      ];
    } catch (_) {
      _reasons = const [];
    }
    return _reasons!;
  }
}

/// PATCH /patient-visits/{id}/move with the visit's new start and end; null
/// when saved, else the server's reason.
Future<String?> moveVisitOnServer(BuildContext context, OrderVisit visit,
    {int? reasonId}) async {
  final id = visit.serverId;
  if (id == null) return 'This visit is not on the server.';
  final r = await moveVisit(
    context,
    id,
    from: ClinicTime.toWire(visit.startAt),
    to: ClinicTime.toWire(visit.endAt),
    reasonId: reasonId,
  );
  return r.success ? null : r.message;
}

/// The routes of the two new endpoints.
class NewDisciplineRepo {
  static String addWithVisits({required int ptId}) =>
      '/discipline/patient/$ptId/add-with-visits';
  static String cancelVisit({required int visitId}) =>
      '/patient-visits/$visitId/cancel';
}

class _TeamRow {
  final String code;
  final String clinician;
  final String imgUrl;
  const _TeamRow(this.code, this.clinician, this.imgUrl);
}

/// GET /discipline/patient/{ptId}: each discipline with its clinician.
Future<List<_TeamRow>> _careTeam(BuildContext context, int patientId) async {
  try {
    final response = await Api(context)
        .get(path: PatientRefferalsRepo.getdisciplanebyid(pt_id: patientId));
    if (response.statusCode != 200 && response.statusCode != 201) return const [];
    final data = response.data;
    final rows = data is Map ? data['data'] : null;
    if (rows is! List) return const [];
    final out = <_TeamRow>[];
    for (final d in rows) {
      if (d is! Map) continue;
      final type = d['employeetypeId'] is Map ? d['employeetypeId'] as Map : const {};
      final emp = d['employeedId'] is Map ? d['employeedId'] as Map : const {};
      final code = '${type['abbreviation'] ?? ''}'.trim();
      if (code.isEmpty) continue;
      rememberDisciplineColor(code, type['color']?.toString());
      final name = [emp['firstName'], emp['lastName']]
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .join(' ');
      out.add(_TeamRow(code, name, '${emp['imgurl'] ?? ''}'));
    }
    return out;
  } catch (e) {
    debugPrint('[NEW-DISCIPLINE] care team: $e');
    return const [];
  }
}

/// Plan of Care frequencies by discipline abbreviation ({} when unavailable).
Future<Map<String, String>> _frequencies(BuildContext context, int patientId) async {
  try {
    final f = await getPocFrequencies(context, patientId);
    return {for (final d in f.disciplines) d.discipline.trim(): d.order};
  } catch (e) {
    debugPrint('[NEW-DISCIPLINE] frequencies: $e');
    return const {};
  }
}
