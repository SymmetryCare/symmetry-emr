import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';

// Map > Optimize Routes: the clinician's working hours (profile), locking a
// visit's time, and saving an optimized route after its preview.

class RoutePlanRepository {
  static const _base = '/patient-visits';
  static const workHours = '$_base/clinician/work-hours';
  static const applyRoute = '$_base/clinician/route/apply';
  static String timeLock(int visitId) => '$_base/$visitId/time-lock';
}

/// A clinician's working hours: [start] / [end] apply ("08:00"); [ownStart] /
/// [ownEnd] are what they saved (null: the office hours apply).
class WorkHours {
  const WorkHours({
    required this.start,
    required this.end,
    required this.source,
    this.ownStart,
    this.ownEnd,
    this.officeStart,
    this.officeEnd,
  });

  final String start;
  final String end;

  /// "profile" | "office" | "default".
  final String source;
  final String? ownStart;
  final String? ownEnd;
  final String? officeStart;
  final String? officeEnd;

  factory WorkHours.fromJson(Map j) {
    String? s(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v';
    return WorkHours(
      start: s(j['start']) ?? '08:00',
      end: s(j['end']) ?? '17:00',
      source: s(j['source']) ?? 'default',
      ownStart: s(j['workStartTime']),
      ownEnd: s(j['workEndTime']),
      officeStart: s(j['officeStartTime']),
      officeEnd: s(j['officeEndTime']),
    );
  }
}

ApiData _failed(Object e) => ApiData(
      statusCode: e is DioException ? (e.response?.statusCode ?? 500) : 500,
      success: false,
      message: e is DioException ? friendlyApiError(e) : AppString.somethingWentWrong,
    );

ApiData _result(Response response, String done) {
  final ok = response.statusCode == 200 || response.statusCode == 201;
  return ApiData(
    statusCode: response.statusCode ?? 500,
    success: ok,
    message: ok ? done : friendlyStatusError(response.statusCode, response.data),
    data: response.data,
  );
}

/// GET the signed-in clinician's working hours.
Future<WorkHours?> getWorkHours(BuildContext context) async {
  try {
    final response = await Api(context).get(path: RoutePlanRepository.workHours);
    if ((response.statusCode == 200 || response.statusCode == 201) && response.data is Map) {
      return WorkHours.fromJson(response.data as Map);
    }
    return null;
  } catch (e) {
    debugPrint('getWorkHours: $e');
    return null;
  }
}

/// PATCH the signed-in clinician's working hours ("08:00", "17:00"); both
/// null clears them (the office hours apply).
Future<ApiData> saveWorkHours(BuildContext context, {String? start, String? end}) async {
  try {
    final response = await Api(context).patch(
      path: RoutePlanRepository.workHours,
      data: {'start': start, 'end': end},
    );
    return _result(response, 'Working hours saved');
  } catch (e) {
    return _failed(e);
  }
}

/// PATCH lock (or unlock) a visit's time.
Future<ApiData> setVisitTimeLock(BuildContext context, int visitId, bool locked) async {
  try {
    final response = await Api(context).patch(
      path: RoutePlanRepository.timeLock(visitId),
      data: {'locked': locked},
    );
    return _result(response, locked ? 'Visit locked' : 'Visit unlocked');
  } catch (e) {
    return _failed(e);
  }
}

/// POST the new times of an optimized route, for [day] ("2026-12-21").
/// [visits]: (visitId, from, to) in the wire format.
Future<ApiData> applyOptimizedRoute(
  BuildContext context, {
  required String day,
  required List<({int visitId, String from, String to})> visits,
}) async {
  try {
    final response = await Api(context).post(
      path: RoutePlanRepository.applyRoute,
      data: {
        'date': day,
        'visits': [
          for (final v in visits)
            {'visitId': v.visitId, 'visiteDateTimeFrom': v.from, 'visitDateTimeTo': v.to},
        ],
      },
    );
    return _result(response, 'Route applied');
  } catch (e) {
    return _failed(e);
  }
}
