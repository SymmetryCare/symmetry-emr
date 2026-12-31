import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/dashboard_emr_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visit_request_map_data.dart';

/// The address map of a visit request for [date]: the patient, the
/// clinician's home and zone, and the clinician's other patients that day.
Future<VisitRequestMapData> getVisitRequestMap(BuildContext context, int visitId, DateTime date) async {
  String two(int n) => n.toString().padLeft(2, '0');
  final day = '${date.year}-${two(date.month)}-${two(date.day)}';
  final res = await Api(context).get(path: '/patient-visits/request-map/$visitId?date=$day');
  if (res.statusCode == 200 && res.data is Map) {
    return VisitRequestMapData.fromJson((res.data as Map).cast<String, dynamic>());
  }
  throw StateError('Could not load the map (${res.statusCode}).');
}

Future<RequestVisitResponseData> getRequestVisitList(
    BuildContext context, {
      required int clinicianId,
      required String visitStatus,
      required String patientName,
    }) async {
  try {
    final response = await Api(context).get(
      path: RequestVisitRepository.getRequestVisitList(
        clinicianId: clinicianId,
        visitStatus: visitStatus,
        patientName: patientName,
      ),
    );
    print("Response::********:::: $response  *******");
    if (response.statusCode == 200 || response.statusCode == 201) {
      return _parseRequestVisits(response.data);
    } else {
      print('Api Error');
      return RequestVisitResponseData(todaysDate: '', visits: []);
    }
  } catch (e) {
    print("Error $e");
    return RequestVisitResponseData(todaysDate: '', visits: []);
  }
}

/// The request list's JSON (GET request_visit/... or pending-request/...).
RequestVisitResponseData _parseRequestVisits(dynamic data) {
  final rawVisits = data['visits'] as List? ?? [];
  List<RequestVisitData> visitsList = [];

  for (var item in rawVisits) {
    final rawVisitList = item['visitList'] as List? ?? [];
    List<VisitListItemData> visitListItems = [];
    for (var v in rawVisitList) {
      visitListItems.add(VisitListItemData(
        visitId: v['visitId'] ?? 0,
        visitDateFrom: v['visitDateFrom'] ?? '',
        visitDateTo: v['visitDateTo'] ?? '',
        employeeTypeId: v['employeeTypeId'] ?? 0,
        employeeTypeAbbreviation: v['employeeTypeAbbreviation'] ?? '',
        employeeTypeColor: v['employeeTypeColor'] ?? '',
      ));
    }

    visitsList.add(RequestVisitData(
      visitId: item['visitId'] ?? 0,
      visitStatus: item['visitStatus'],
      visitDateTime: item['visitDateTime'],
      warning: item['warning'],
      ptId: item['pt_id'] ?? 0,
      mrn: item['mrn'] ?? 0,
      patientName: item['patientName'] ?? '',
      patientImage: item['patientImage'] ?? '',
      patientGenderId: item['patientGenderId'] ?? 0,
      genderName: item['genderName'] ?? '',
      patientAge: item['patientAge'] ?? 0,
      primaryDiagnosisId: item['primaryDiagnosisId'] ?? 0,
      primaryDiagnosisName: item['primaryDiagnosisName'] ?? '',
      visitType: item['visitType'] ?? '',
      visitTimeframeFrom: item['visitTimeframeFrom'] ?? '',
      visitTimeframeTo: item['visitTimeframeTo'] ?? '',
      timeFrameFrom: item['timeFrameFrom'] ?? '',
      timeFrameTo: item['timeFrameTo'] ?? '',
      canApproveDifferentDay: item['canApproveDifferentDay'] != false,
      autoAssignRequest: item['autoAssignRequest'] == true,
      requestType: item['requestType'],
      isZone: item['isZone'] ?? '',
      zoneId: item['zoneId'] ?? 0,
      zoneName: item['zoneName'] ?? '',
      patientAddress: item['patientAddress'] ?? '',
      distance: (item['distance'] ?? 0).toDouble(),
      visitNote: item['visit_note'] ?? '',
      visitCharge: (item['visit_charge'] ?? 0).toDouble(),
      visitList: visitListItems,
    ));
  }

  return RequestVisitResponseData(
    todaysDate: data['todaysDate'] ?? '',
    visits: visitsList,
  );
}

/// One visit request still waiting for [clinicianId]'s answer, whatever its
/// date (GET /patient-visits/pending-request/:clinicianId/:visitId), or null
/// once it was answered, taken by someone else, or is not theirs. For the
/// notification panel's Accept / Decline.
Future<RequestVisitData?> getPendingVisitRequest(
  BuildContext context, {
  required int clinicianId,
  required int visitId,
}) async {
  try {
    final response = await Api(context).get(
      path: RequestVisitRepository.getPendingVisitRequest(clinicianId: clinicianId, visitId: visitId),
    );
    if (response.statusCode != 200 && response.statusCode != 201) return null;
    final visits = _parseRequestVisits(response.data).visits;
    return visits.where((v) => v.visitId == visitId).firstOrNull;
  } catch (e) {
    debugPrint('Pending visit request $visitId failed: $e');
    return null;
  }
}

Future<ApiData> approveAllVisits(
    BuildContext context,
    List<int> visitIds,
    ) async {
  try {
    var response = await Api(context).post(
      path: RequestVisitRepository.approveAll,
      data: {"visitIds": visitIds},
    );
    print(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      print("Visits approved");
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.data['message'] ?? response.statusMessage!,
      );
    } else {
      print("Error 1");
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: response.data['message'],
      );
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
      statusCode: 404,
      success: false,
      message: friendlyApiError(e),
    );
  }
}

// Future<ApiData> approveSingleVisit(
//     BuildContext context,
//     int visitId,
//     ) async {
//   try {
//     var response = await Api(context).patch(
//       path: RequestVisitRepository.approveSingle(visitId: visitId),
//       data: {"visitId": visitId},
//     );
//     print(response);
//     if (response.statusCode == 200 || response.statusCode == 201) {
//       print("Visit approved");
//       return ApiData(
//         statusCode: response.statusCode!,
//         success: true,
//         message: response.data['message'] ?? response.statusMessage!,
//       );
//     } else {
//       print("Error 1");
//       return ApiData(
//         statusCode: response.statusCode!,
//         success: false,
//         message: response.data['message'],
//       );
//     }
//   } catch (e) {
//     print("Error $e");
//     return ApiData(
//       statusCode: 404,
//       success: false,
//       message: friendlyApiError(e),
//     );
//   }
// }

// Future<ApiData> rejectVisit(
//     BuildContext context,
//     int visitId,
//     String reason,
//     ) async {
//   try {
//     var response = await Api(context).post(
//       path: EMRDashboardRepo.rejectApproveVisit,
//       data: {
//         "visitId": visitId,
//         "reason": reason,
//       },
//     );
//     print(response);
//     if (response.statusCode == 200 || response.statusCode == 201) {
//       print("Visit rejected");
//       return ApiData(
//         statusCode: response.statusCode!,
//         success: true,
//         message: response.data['message'] ?? response.statusMessage!,
//       );
//     } else {
//       print("Error 1");
//       return ApiData(
//         statusCode: response.statusCode!,
//         success: false,
//         message: response.data['message'],
//       );
//     }
//   } catch (e) {
//     print("Error $e");
//     return ApiData(
//       statusCode: 404,
//       success: false,
//       message: friendlyApiError(e),
//     );
//   }
// }




///post  reject
Future<ApiData> rejectVisit(
    BuildContext context,
    int visitId,
    String rejectedReason,
    String noteToScheduler,
    ) async {
  try {
    var response = await Api(context).post(
      path: EMRDashboardRepo.rejectApproveVisit,
      data: {
        "visitId": visitId,
        "rejectedReason": rejectedReason,
        "isVisitAccepted": false,
        "noteToScheduler": noteToScheduler,

      },
    );
    print(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      print("Visit rejected");
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.data['message'] ?? response.statusMessage!,
      );
    } else {
      print("Error 1");
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: response.data['message'],
      );
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
      statusCode: 404,
      success: false,
      message: friendlyApiError(e),
    );
  }
}





///post on other day
///
Future<ApiData> approveVisitForDifferentDay(
    BuildContext context,
    int visitId,
    String newDate,
    String startTime,
    String endTime, {
    String? delayReason,
  }) async {
  try {
    var response = await Api(context).post(
      path: RequestVisitRepository.approveForDifferentDay,
      data: {
        "visitId": visitId,
        "newDate": newDate,
        "startTime": startTime,
        "endTime": endTime,
        // Outside the requested dates: why it is delayed (a Physician Order
        // is started with it; `data.delayOrder` names it).
        if (delayReason != null && delayReason.trim().isNotEmpty)
          "delayReason": delayReason.trim(),
      },
    );
    print(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      print("Visit approved for different day");
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage ?? '',
        data: response.data,
      );
    } else {
      print("Error 1");
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: response.data['message'],
      );
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
      statusCode: 404,
      success: false,
      message: friendlyApiError(e),
    );
  }
}



Future<ApiData> approveRejectedVisit(
    BuildContext context,
    int visitId,
    String startTime,
    String endTime,
    ) async {
  try {
    var response = await Api(context).post(
      path: RequestVisitRepository.approve,
      data: {
        "visitId": visitId,
        "startTime": startTime,
        "endTime": endTime,
      },
    );
    print(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      print("Rejected visit approved");
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
      );
    } else {
      print("Error 1");
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: response.data['message'],
      );
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
      statusCode: 404,
      success: false,
      message: friendlyApiError(e),
    );
  }
}