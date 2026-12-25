import 'package:flutter/material.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';

import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/case_confidence_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/case_confidence_repo.dart';

Future<CaseConferenceResponseData> getCaseConferenceList(
    BuildContext context, {
      required int tabIndex,
      required int page,
      required int limit,
      int? patientId,
      int? employeeId,
      String? dateFrom,
      String? dateTo,
    }) async {
  List<CaseConferenceData> itemsList = [];
  try {
    final String?  tab = CaseConferenceRepository.tabValues[tabIndex];

    final response = await Api(context).get(
      path: CaseConferenceRepository.getCaseConference(
        tab: tab,
        page: page,
        limit: limit,
        patientId: patientId,
        employeeId: employeeId,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      for (final item in response.data['data']) {
        itemsList.add(
            CaseConferenceData.fromJson(Map<String, dynamic>.from(item)));
      }

      print("Response:::::: ${response}");

      return CaseConferenceResponseData(
        data:  itemsList,
        total: response.data['total'],
        page:  response.data['page'],
        limit: response.data['limit'],
      );
    } else {
      print('Api Error');
      return CaseConferenceResponseData(data: itemsList);
    }
  } catch (e) {
    print("Error $e");
    return CaseConferenceResponseData(data: itemsList);
  }
}