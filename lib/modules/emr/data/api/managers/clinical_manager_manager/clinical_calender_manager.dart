import 'package:flutter/material.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';

import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_calender_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/clinical_calender_repo.dart';

Future<ClinicianCalendarData?> getClinicianCalendar(
    BuildContext context,
    String dateFrom,
    String dateTo, {
      String? clinicianIds,
    }) async {
  try {
    String path = ClinicianCalendarRepository.getClinicianCalendar(
      dateFrom: dateFrom,
      dateTo: dateTo,
      clinicianIds: clinicianIds,
    );

    final response = await Api(context).get(path: path);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dateRange = response.data['dateRange'];
      final List<ClinicianCalendarVisitData> visitsList = [];

      for (var item in response.data['visits']) {
        final c = item['clinician'];

        // clinician can be null when visit is unassigned - build null-safe
        ClinicianCalendarClinicianData? clinicianData;
        if (c is Map) {
          final et = c['employee_type'];

          ClinicianCalendarEmployeeTypeData? employeeTypeData;
          if (et is Map) {
            employeeTypeData = ClinicianCalendarEmployeeTypeData(
              employeeTypeId: et['employeeTypeId'],
              employeeType:   et['employeeType'],
              abbreviation:   et['abbreviation'],
              color:          et['color'],
            );
          }

          clinicianData = ClinicianCalendarClinicianData(
            employeeId: c['employeeId'],
            name:       c['name'],
            imgurl:     c['imgurl'],
            employeeType: employeeTypeData,
          );
        }

        visitsList.add(
          ClinicianCalendarVisitData(
            visitId:            item['visitId'],
            patientId:          item['patientId'],
            patientName:        item['patientName'],
            patientImgUrl:      item['patientImgUrl'],
            visitTypeName:      item['visitTypeName'],
            visiteDateTimeFrom: item['visiteDateTimeFrom'],
            visitDateTimeTo:    item['visitDateTimeTo'],
            isVisitCompleted:   item['isVisitCompleted'],
            isVisitMissed:      item['isVisitMissed'],
            isRescheduled:      item['isRescheduled'],
            onWay:              item['onWay'],
            inZone:             item['inZone'],
            clinician: clinicianData,
          ),
        );
      }

      print("Response::::${response}");
      return ClinicianCalendarData(
        dateRangeFrom: dateRange['from'],
        dateRangeTo:   dateRange['to'],
        visits:        visitsList,
      );
    } else {
      print('Api Error');
      return null;
    }
  } catch (e) {
    print("Error $e");
    return null;
  }
}