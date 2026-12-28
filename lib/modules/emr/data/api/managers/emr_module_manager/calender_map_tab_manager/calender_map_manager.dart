import 'package:flutter/material.dart';

import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/setting_profile_emr_repo/profile_secton_repo.dart';

Future<List<ClinicianCalendarVisitData>?> getClinicianCalendarVisits({
  required BuildContext context,
  required String dateFrom,
  required String dateTo,
}) async {
  try {
    print(
        "getClinicianCalendarVisits called >> dateFrom: $dateFrom | dateTo: $dateTo");

    final response = await Api(context).get(
      path: ProfileSectonRepo.getClinicianCalendar(
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
    );

    print("getClinicianCalendarVisits statusCode >> ${response.statusCode}");
    print("getClinicianCalendarVisits response >> ${response.data}");

    if (response.statusCode == 200 || response.statusCode == 201) {
      final List<dynamic> visitsList = response.data['visits'] ?? [];
      final List<dynamic> holidaysRaw = response.data['holidays'] ?? [];

      final List<HolidayData> holidays = holidaysRaw
          .map((h) => HolidayData.fromJson(h as Map<String, dynamic>))
          .toList();

      print("getClinicianCalendarVisits visits count >> ${visitsList.length}");

      return visitsList.map((visit) {
        return ClinicianCalendarVisitData(
          visitId: visit['visitId'] ?? 0,
          patientId: visit['patientId'] ?? 0,
          patientName: visit['patientName'] ?? '',
          patientImgUrl: visit['patientImgUrl'] ?? '',
          primaryDiagnosis: visit['primaryDiagnosis'] ?? '',
          visitTypeName: visit['visitTypeName'] ?? '',
          isAuthorized: visit['isAuthorized'] ?? false,
          location: visit['location'] ?? '',
          distance: visit['distance'] ?? '',
          inZone: visit['inZone'] ?? false,
          visiteDateTimeFrom: visit['visiteDateTimeFrom'] ?? '',
          visitDateTimeTo: visit['visitDateTimeTo'] ?? '',
          isVisitCompleted: visit['isVisitCompleted'] ?? false,
          isVisitMissed: visit['isVisitMissed'] ?? false,
          isRescheduled: visit['isRescheduled'] ?? false,
          onWay: visit['onWay'] ?? false,
          holidayList: holidays,
          discipline: visit['discipline']?.toString(),
          disciplineColor: visit['disciplineColor']?.toString(),
          timeLocked: visit['timeLocked'] == true,
        );
      }).toList();
    } else {
      print(
          "getClinicianCalendarVisits error statusCode >> ${response.statusCode}");
      debugPrint("Clinician calendar error: ${response.statusCode}");
      return null;
    }
  } catch (e) {
    print("getClinicianCalendarVisits catch error >> $e");
    debugPrint("getClinicianCalendarVisits error: $e");
    return null;
  }
}

/// For a clinician who does not do reassessments (RN, LVN, ...): the PT / OT /
/// ST reassessment visits of their patients between [dateFrom] and [dateTo]
/// (YYYY-MM-DD), read-only ([ClinicianCalendarVisitData.teamVisit]). Empty
/// for a PT / OT / ST; null when it could not load.
Future<List<ClinicianCalendarVisitData>?> getTeamReassessments({
  required BuildContext context,
  required String dateFrom,
  required String dateTo,
}) async {
  try {
    final response = await Api(context).get(
      path: ProfileSectonRepo.getTeamReassessments(dateFrom: dateFrom, dateTo: dateTo),
    );
    if (response.statusCode != 200 && response.statusCode != 201) return null;
    final data = response.data;
    final List<dynamic> list = data is Map ? (data['visits'] as List? ?? const []) : const [];
    return [
      for (final v in list.whereType<Map>())
        ClinicianCalendarVisitData(
          visitId: (v['visitId'] as num?)?.toInt() ?? 0,
          patientId: (v['patientId'] as num?)?.toInt() ?? 0,
          patientName: v['patientName']?.toString() ?? '',
          patientImgUrl: v['patientImgUrl']?.toString() ?? '',
          visitTypeName: v['visitTypeName']?.toString() ?? '',
          visiteDateTimeFrom: v['visiteDateTimeFrom']?.toString() ?? '',
          visitDateTimeTo: v['visitDateTimeTo']?.toString() ?? '',
          isVisitCompleted: v['isVisitCompleted'] == true,
          isVisitMissed: v['isVisitMissed'] == true,
          isRescheduled: v['isRescheduled'] == true,
          onWay: false,
          inZone: false,
          discipline: v['discipline']?.toString(),
          disciplineColor: v['disciplineColor']?.toString(),
          canMove: false,
          canAssignToMe: false,
          teamVisit: true,
          clinicianName: v['clinicianName']?.toString(),
        ),
    ];
  } catch (e) {
    debugPrint('getTeamReassessments error: $e');
    return null;
  }
}

/// Every visit of one patient between [dateFrom] and [dateTo] (YYYY-MM-DD),
/// all clinicians and disciplines, for the Patient Calendar. The patient is
/// the same on every visit, so each one is named after its clinician:
/// [ClinicianCalendarVisitData.patientName] is the clinician's name,
/// [ClinicianCalendarVisitData.patientImgUrl] their photo and
/// [ClinicianCalendarVisitData.primaryDiagnosis] their role.
Future<List<ClinicianCalendarVisitData>?> getPatientCalendarVisits({
  required BuildContext context,
  required int patientId,
  required String dateFrom,
  required String dateTo,
}) async {
  try {
    final response = await Api(context).get(
      path: ProfileSectonRepo.getPatientCalendar(
        patientId: patientId,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      debugPrint('Patient calendar error: ${response.statusCode}');
      return null;
    }
    final data = response.data;
    final List<dynamic> rows = data is List ? data : (data?['visits'] ?? []);
    return [
      for (final raw in rows)
        if (raw is Map)
          patientCalendarVisitFromJson(raw.cast<String, dynamic>()),
    ];
  } catch (e) {
    debugPrint('getPatientCalendarVisits error: $e');
    return null;
  }
}

/// One `calendar-by-patient` row as a calendar visit named after its clinician.
ClinicianCalendarVisitData patientCalendarVisitFromJson(
    Map<String, dynamic> v) {
  final employee = v['employee'] is Map
      ? (v['employee'] as Map).cast<String, dynamic>()
      : const <String, dynamic>{};
  final type = v['employeeType'] is Map
      ? (v['employeeType'] as Map).cast<String, dynamic>()
      : const <String, dynamic>{};
  final name = [employee['firstName'], employee['lastName']]
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .join(' ');
  // Task 3.3: held until the Physician Order is signed (no clinician yet).
  final held = isHeldForSignature(v);
  return ClinicianCalendarVisitData(
    visitId: (v['visitId'] as num?)?.toInt() ?? 0,
    patientId: (v['pt_id'] as num?)?.toInt() ?? 0,
    patientName: held ? kWaitingForSignature : (name.isEmpty ? 'Unassigned' : name),
    waitingForSignature: held,
    patientImgUrl: '${employee['imgurl'] ?? ''}',
    primaryDiagnosis: '${type['employeeType'] ?? ''}',
    visitTypeName: '${v['typeOfVisitName'] ?? ''}',
    visiteDateTimeFrom: '${v['visiteDateTimeFrom'] ?? ''}',
    visitDateTimeTo: '${v['visitDateTimeTo'] ?? ''}',
    isVisitCompleted: v['isVisitCompleted'] == true,
    isVisitMissed: v['isVisitMissed'] == true,
    isRescheduled: v['isRescheduled'] == true,
    onWay: v['onWay'] == true,
    discipline: type['abbreviation']?.toString(),
    disciplineColor: type['color']?.toString(),
    canMove: v['canMove'] is bool ? v['canMove'] as bool : null,
    canAssignToMe: v['canAssignToMe'] == true,
  );
}
