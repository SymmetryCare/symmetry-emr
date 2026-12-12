import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/setting_profile_emr_repo/profile_secton_repo.dart';

/// Message the backend sent with an error (Nest puts it in `message`, which
/// is a string or a list of strings), else [fallback].
String _errorMessage(Object? data, String fallback) {
  if (data is Map) {
    final m = data['message'];
    if (m is String && m.isNotEmpty) return m;
    if (m is List && m.isNotEmpty) return m.join('\n');
  }
  return fallback;
}

bool _ok(Response r) =>
    r.statusCode != null && r.statusCode! >= 200 && r.statusCode! < 300;

/// Turns a response or a thrown error into an [ApiData]. A 409 (the alert
/// was changed by someone else) comes back with the server's message.
ApiData _result(Response r, String okMessage) => ApiData(
      statusCode: r.statusCode ?? 500,
      success: _ok(r),
      message: _ok(r)
          ? _errorMessage(r.data, okMessage)
          : _errorMessage(r.data, 'Request failed (${r.statusCode})'),
      data: r.data is Map ? (r.data as Map)['data'] : null,
    );

ApiData _failure(Object e) {
  if (e is DioException && e.response != null) {
    return ApiData(
      statusCode: e.response!.statusCode ?? 500,
      success: false,
      message: _errorMessage(e.response!.data, 'Request failed'),
    );
  }
  debugPrint('alert request error: $e');
  return ApiData(statusCode: 500, success: false, message: 'Server error');
}

/// Alerts of one tab. Returns null when the request fails (the screen shows
/// "Couldn't load alerts"); an empty list means there really are none.
/// Unresolved first, newest first (the server sorts).
Future<List<ClinicianAlertData>?> getAlertsByPatient({
  required BuildContext context,
  required int patientId,
  required String alertType, // 'patient' | 'visit' | 'discipline'
  int? episodeId,
  bool? includeResolved,
}) async {
  try {
    final response = await Api(context).get(
      path: ProfileSectonRepo.getAlertByPatient(
        patientId: patientId,
        alertType: alertType,
        episodeId: episodeId,
        includeResolved: includeResolved,
      ),
    );
    if (!_ok(response)) {
      debugPrint('getAlertsByPatient status ${response.statusCode}');
      return null;
    }
    final list = (response.data is Map ? response.data['data'] : null) as List?;
    return (list ?? const [])
        .whereType<Map>()
        .map((a) => ClinicianAlertData.fromJson(Map<String, dynamic>.from(a)))
        .toList();
  } catch (e) {
    debugPrint('getAlertsByPatient error: $e');
    return null;
  }
}

/// Tab badge counts. Null on failure.
Future<AlertCounts?> getAlertCounts({
  required BuildContext context,
  required int patientId,
}) async {
  try {
    final response = await Api(context).get(
      path: ProfileSectonRepo.alertCountsByPatient(patientId: patientId),
    );
    if (!_ok(response) || response.data is! Map) return null;
    final data = response.data['data'];
    return data is Map
        ? AlertCounts.fromJson(Map<String, dynamic>.from(data))
        : null;
  } catch (e) {
    debugPrint('getAlertCounts error: $e');
    return null;
  }
}

/// Add / Edit Alert category dropdown. Null on failure.
Future<List<AlertCategory>?> getAlertCategories({
  required BuildContext context,
}) async {
  try {
    final response =
        await Api(context).get(path: ProfileSectonRepo.alertCategories);
    if (!_ok(response) || response.data is! Map) return null;
    final list = (response.data['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((c) => AlertCategory('${c['key']}', '${c['label'] ?? c['key']}'))
        .toList();
  } catch (e) {
    debugPrint('getAlertCategories error: $e');
    return null;
  }
}

/// A visit a new visit alert can point at.
class AlertVisitTarget {
  final int visitId;
  final String label; // "12/03/2026 · SN · Skilled Nursing Visit Note"
  const AlertVisitTarget(this.visitId, this.label);
}

/// A discipline (employee type) on the patient's care team.
class AlertDisciplineTarget {
  final int disciplineId;
  final String name;
  final String? abbreviation;
  const AlertDisciplineTarget(this.disciplineId, this.name, this.abbreviation);
}

class AlertTargets {
  final List<AlertVisitTarget> visits;
  final List<AlertDisciplineTarget> disciplines;
  const AlertTargets(this.visits, this.disciplines);
}

/// GET /alert/ByPatient/:id/targets: the visits and disciplines the Add Alert
/// form offers on the Visit / Discipline tabs. Null on failure.
Future<AlertTargets?> getAlertTargets({
  required BuildContext context,
  required int patientId,
}) async {
  try {
    final response = await Api(context).get(
        path: ProfileSectonRepo.alertTargetsByPatient(patientId: patientId));
    if (!_ok(response) || response.data is! Map) return null;
    final data = (response.data['data'] as Map?) ?? const {};
    return AlertTargets(
      [
        for (final v in (data['visits'] as List? ?? const []).whereType<Map>())
          AlertVisitTarget(
              (v['visit_id'] as num).toInt(), '${v['label'] ?? v['visit_id']}'),
      ],
      [
        for (final d
            in (data['disciplines'] as List? ?? const []).whereType<Map>())
          AlertDisciplineTarget((d['discipline_id'] as num).toInt(),
              '${d['discipline'] ?? ''}', d['abbreviation']?.toString()),
      ],
    );
  } catch (e) {
    debugPrint('getAlertTargets error: $e');
    return null;
  }
}

/// POST /alert. Creates an EMR patient alert (no `user_id`: the creator is the
/// signed-in user). Only the type and the body are required; the backend
/// makes the heading from the body when none is sent. Category and priority
/// are optional;
/// `visitId` for visit alerts, `disciplineId` for discipline alerts.
/// `data` of the result is the created alert.
Future<ApiData> createAlert({
  required BuildContext context,
  required int patientId,
  required String alertType,
  String? category,
  String? priority,
  String? alertHeading,
  required String alertBody,
  List<int> clinicianIds = const [],
  int? episodeId,
  int? visitId,
  int? disciplineId,
}) async {
  try {
    final response = await Api(context).post(
      path: ProfileSectonRepo.createAlert,
      data: {
        'fk_pt_id': patientId,
        'alert_type': alertType,
        if (category != null) 'category': category,
        if (priority != null) 'priority': priority,
        if (alertHeading != null && alertHeading.trim().isNotEmpty)
          'alert_heading': alertHeading,
        'alert_body': alertBody,
        'clinician_id': clinicianIds,
        if (episodeId != null && episodeId > 0) 'episode_id': episodeId,
        if (visitId != null) 'visit_id': visitId,
        if (disciplineId != null) 'discipline_id': disciplineId,
      },
    );
    return _result(response, 'Alert created successfully');
  } catch (e) {
    return _failure(e);
  }
}

/// PATCH /alert/:id. Partial update: only the given fields are sent. Pass the
/// alert's `updatedAt` so the server can answer 409 when it changed meanwhile.
/// The tab and the patient can't be changed.
Future<ApiData> patchAlert({
  required BuildContext context,
  required int alertId,
  String? updatedAt,
  String? alertHeading,
  String? alertBody,
  String? category,
  String? priority,
  List<int>? clinicianIds,
  int? episodeId,
  int? visitId,
  int? disciplineId,
}) async {
  try {
    final response = await Api(context).patch(
      path: ProfileSectonRepo.updateAlert(alertId: alertId),
      data: {
        if (updatedAt != null) 'updated_at': updatedAt,
        if (alertHeading != null) 'alert_heading': alertHeading,
        if (alertBody != null) 'alert_body': alertBody,
        if (category != null) 'category': category,
        if (priority != null) 'priority': priority,
        if (clinicianIds != null) 'clinician_id': clinicianIds,
        if (episodeId != null) 'episode_id': episodeId,
        if (visitId != null) 'visit_id': visitId,
        if (disciplineId != null) 'discipline_id': disciplineId,
      },
    );
    return _result(response, 'Alert updated successfully');
  } catch (e) {
    return _failure(e);
  }
}

/// POST /alert/:id/resolve, with an optional note.
Future<ApiData> resolveAlert({
  required BuildContext context,
  required int alertId,
  String? note,
}) async {
  try {
    final response = await Api(context).post(
      path: ProfileSectonRepo.resolveAlert(alertId: alertId),
      data: {if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
    );
    return _result(response, 'Alert resolved');
  } catch (e) {
    return _failure(e);
  }
}

/// POST /alert/:id/reopen.
Future<ApiData> reopenAlert({
  required BuildContext context,
  required int alertId,
}) async {
  try {
    final response = await Api(context).post(
      path: ProfileSectonRepo.reopenAlert(alertId: alertId),
      data: const {},
    );
    return _result(response, 'Alert reopened');
  } catch (e) {
    return _failure(e);
  }
}

/// POST /alert/:id/attachments (multipart field `file`; image or PDF, at most
/// 10 MB). Give the picked file as [bytes] (web) or [filePath] (desktop/mobile).
Future<ApiData> uploadAlertAttachment({
  required BuildContext context,
  required int alertId,
  required String fileName,
  Uint8List? bytes,
  String? filePath,
}) async {
  try {
    Api(context); // makes sure the shared Dio instance exists
    final MultipartFile file;
    if (bytes != null) {
      file = MultipartFile.fromBytes(bytes, filename: fileName);
    } else if (filePath != null) {
      file = await MultipartFile.fromFile(filePath, filename: fileName);
    } else {
      return ApiData(
          statusCode: 400, success: false, message: 'No file selected');
    }
    final response = await Api.dio.post(
      ProfileSectonRepo.alertAttachments(alertId: alertId),
      data: FormData.fromMap({'file': file}),
      options: Options(contentType: 'multipart/form-data'),
    );
    return _result(response, 'Attachment added');
  } catch (e) {
    return _failure(e);
  }
}

/// DELETE /alert/:id/attachments/:attachmentId (the `id` from the alert's
/// attachments list).
Future<ApiData> deleteAlertAttachment({
  required BuildContext context,
  required int alertId,
  required int attachmentId,
}) async {
  try {
    final response = await Api(context).delete(
      path: ProfileSectonRepo.alertAttachment(
          alertId: alertId, attachmentId: attachmentId),
    );
    return _result(response, 'Attachment removed');
  } catch (e) {
    return _failure(e);
  }
}

/// DELETE /alert/:id (soft delete; clinicians may delete only their own).
Future<ApiData> deleteAlert({
  required BuildContext context,
  required int alertId,
}) async {
  try {
    final response = await Api(context).delete(
      path: ProfileSectonRepo.deleteAlert(alertId: alertId),
    );
    return _result(response, 'Alert deleted');
  } catch (e) {
    return _failure(e);
  }
}
