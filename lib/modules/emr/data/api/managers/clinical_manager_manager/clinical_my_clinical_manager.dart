import 'package:flutter/material.dart';

import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_my_clinical_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/clinical_my_clinical_repo.dart';

Future<PatientFormStaffResponseData> getPatientFormStaff(
    BuildContext context, {
      String  type       = 'clinician',
      String? search,
      String? employment,
      String? zoneIds,
      String? employeeTypeIds,
      String? ptoFrom,
      String? ptoTo,
      int?    productivityMin,
      int?    productivityMax,
      int     page       = 1,
      int     limit      = 10,
    }) async {
  List<PatientFormStaffData> itemsList = [];
  int total      = 0;
  int limitOut   = limit;
  int totalPages = 0;
  int pageOut    = page;
  try {
    String path = PatientFormStaffRepository.getStaffByType(type: type);
    path += '&page=$page&limit=$limit';
    if (search != null)          path += '&search=$search';
    if (employment != null)      path += '&employment=$employment';
    if (zoneIds != null)         path += '&zoneIds=$zoneIds';
    if (employeeTypeIds != null) path += '&employeeTypeIds=$employeeTypeIds';
    if (ptoFrom != null)         path += '&ptoFrom=$ptoFrom';
    if (ptoTo != null)           path += '&ptoTo=$ptoTo';
    if (productivityMin != null) path += '&productivityMin=$productivityMin';
    if (productivityMax != null) path += '&productivityMax=$productivityMax';

    // Debug aid: confirms exact query string sent for skill/zone/PTO filters.
    print("PatientFormStaff request path:::::$path");

    final response = await Api(context).get(path: path);
    if (response.statusCode == 200 || response.statusCode == 201) {
      total      = response.data['total']      ?? 0;
      pageOut    = response.data['page']       ?? page;
      limitOut   = response.data['limit']      ?? limit;
      totalPages = response.data['totalPages'] ?? 0;

      for (var item in response.data['data']) {
        final empType  = item['employee_type'];
        final zoneData = item['zone'];
        final pto      = item['nextScheduledPto'];

        itemsList.add(
          PatientFormStaffData(
            employeeId:     item['employeeId'],
            name:           item['name'] ?? '',
            imgurl:         item['imgurl'],
            totalTaskCount: item['totalTaskCount'] ?? 0,
            employeeType: EmployeeTypeData(
              employeeTypeId: empType['employeeTypeId'],
              employeeType:   empType['employeeType'],
              abbreviation:   empType['abbreviation'],
              color:          empType['color'],
            ),
            zone: ZoneData(
              zoneId:   zoneData['zoneId'],
              zoneName: zoneData['zoneName'],
            ),
            nextScheduledPto: pto == null
                ? null
                : NextScheduledPtoData(
              id:        pto['id'],
              startDate: pto['startDate'],
              endDate:   pto['endDate'],
              reason:    pto['reason'],
            ),
          ),
        );
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return PatientFormStaffResponseData(
      data:       itemsList,
      total:      total,
      page:       pageOut,
      limit:      limitOut,
      totalPages: totalPages,
    );
  } catch (e) {
    print("Error $e");
    return PatientFormStaffResponseData(data: itemsList);
  }
}