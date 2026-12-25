import 'package:flutter/material.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_tasks_poc_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/my_tasks_poc_repo.dart';

Future<PocResponseData> getPocList(
    BuildContext context, {
      String? search,
      String? formType,
      String? formDateFrom,
      String? formDateTo,
      int? clinicianId,
      String? submissionDateFrom,
      String? submissionDateTo,
      int? codingStaffId,
      int? qaStaffId,
      String? status,
      int page  = 1,
      int limit = 20,
    }) async {
  List<PocData> itemsList = [];
  int total      = 0;
  int totalPages = 0;
  try {
    final response = await Api(context).get(
      path: PocRepository.getPoc(
        search:             search,
        formType:           formType,
        formDateFrom:       formDateFrom,
        formDateTo:         formDateTo,
        clinicianId:        clinicianId,
        submissionDateFrom: submissionDateFrom,
        submissionDateTo:   submissionDateTo,
        codingStaffId:      codingStaffId,
        qaStaffId:          qaStaffId,
        status:             status,
        page:               page,
        limit:              limit,
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      total      = response.data['total'] ?? 0;
      totalPages = (total / limit).ceil();

      for (var item in response.data['data']) {
        final p  = item['patient'];
        final c  = item['clinician'];
        final q  = item['qa'];
        final cs = item['coding_staff'];
        final pd = p['primary_diagnosis'];

        // status_history
        List<PocStatusHistoryData> historyList = [];
        for (var sh in (item['status_history'] ?? [])) {
          final cb = sh['changed_by'];
          historyList.add(
            PocStatusHistoryData(
              fromStatus: sh['from_status'] ?? '',
              toStatus:   sh['to_status']   ?? '',
              note:       sh['note'],
              changedBy: PocChangedByData(
                employeeId: cb['employee_id'] ?? 0,
                name:       cb['name']        ?? '',
              ),
              changedAt: sh['changed_at'] ?? '',
            ),
          );
        }

        // subForms
        List<PocSubFormData> subFormList = [];
        for (var sf in (item['subForms'] ?? [])) {
          subFormList.add(
            PocSubFormData(
              id:          sf['id']          ?? 0,
              subFormId:   sf['subFormId']   ?? 0,
              subFormName: sf['subFormName'] ?? '',
              isFilled:    sf['isFilled']    ?? false,
            ),
          );
        }

        // diagnosis
        PocDiagnosisData? diagnosis;
        if (pd != null) {
          diagnosis = PocDiagnosisData(
            dgnId:   pd['dgn_id']   ?? 0,
            dgnName: pd['dgn_name'] ?? '',
            dgnCode: pd['dgn_code'] ?? '',
          );
        }

        // clinician (nullable)
        PocClinicianData? clinician;
        if (c != null) {
          clinician = PocClinicianData(
            staffId:              c['staff_id']               ?? 0,
            name:                 c['name']                   ?? '',
            imgurl:               c['imgurl']                 ?? '',
            color:                c['color']                  ?? '',
            abbreviation:         c['abbreviation']           ?? '',
            timelyFilingDeadline: c['timely_filing_deadline'],
          );
        }

        // qa (nullable)
        PocStaffData? qa;
        if (q != null) {
          qa = PocStaffData(
            staffId:              q['staff_id']               ?? 0,
            name:                 q['name']                   ?? '',
            color:                q['color']                  ?? '',
            abbreviation:         q['abbreviation']           ?? '',
            timelyFilingDeadline: q['timely_filing_deadline'],
          );
        }

        // coding_staff (nullable)
        PocStaffData? codingStaff;
        if (cs != null) {
          codingStaff = PocStaffData(
            staffId:              cs['staff_id']              ?? 0,
            name:                 cs['name']                  ?? '',
            color:                cs['color']                 ?? '',
            abbreviation:         cs['abbreviation']          ?? '',
            timelyFilingDeadline: cs['timely_filing_deadline'],
          );
        }

        itemsList.add(
          PocData(
            patientFormId:    item['patient_form_id']    ?? 0,
            formId:           item['form_id']            ?? 0,
            formName:         item['formName']           ?? '',
            status:           item['status']             ?? '',
            createdAt:        item['created_at']         ?? '',
            updatedAt:        item['updated_at']         ?? '',
            dateOfSubmission: item['date_of_submission'],
            patient: PocPatientData(
              ptId:                  p['pt_id']                     ?? 0,
              name:                  p['name']                     ?? '',
              mrn:                   p['mrn']                      ?? 0,
              chartNo:               p['chart_no']?.toString()     ?? '',
              imgurl:                p['imgurl']                   ?? '',
              rptiInsuranceProvider: p['rpti_insurance_provider']   ?? '',
              fkPtPrimaryDiagnosis:  p['fk_pt_primary_diagnosis']  ?? 0,
              primaryDiagnosis:      diagnosis,
            ),
            clinician:     clinician,
            qa:            qa,
            codingStaff:   codingStaff,
            subForms:      subFormList,
            statusHistory: historyList,
          ),
        );
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return PocResponseData(
      data:       itemsList,
      total:      total,
      page:       page,
      limit:      limit,
      totalPages: totalPages,
    );
  } catch (e) {
    print("Error $e");
    return PocResponseData(data: itemsList);
  }
}