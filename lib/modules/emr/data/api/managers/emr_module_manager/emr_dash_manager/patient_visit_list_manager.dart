import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/pending_assistant_form.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/dashboard_emr_repo.dart';

Future<PatientvisitListEmrModel> getEmrPatientVisitList({
  required BuildContext context,
  required String searchFilter,
}) async {
  PatientvisitListEmrModel? itemsData;
  try {
    final response = await Api(context).get(
        path: EMRDashboardRepo.patientVisitWithFilter(filter: searchFilter));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final List<EmrPatientVisitModel> listData = [];

      final List<dynamic> dataList = response.data['visits'] ?? [];

      for (var item in dataList) {
        listData.add(EmrPatientVisitModel(
          visitId: item['visitId'] ?? 0,
          patientId: item['patientId'] ?? 0,
          patientName: item['patientName'] ?? '',
          patientImgUrl: item['patientImgUrl'] ?? '',
          primaryDiagnosis: item['primaryDiagnosis'] ?? '',
          visitTypeName: item['visitTypeName'] ?? '',
          isAuthorized: item['isAuthorized'] ?? false,
          visiteDateTimeFrom: item['visiteDateTimeFrom'] ?? '',
          visitDateTimeTo: item['visitDateTimeTo'] ?? '',
          isVisitCompleted: item['isVisitCompleted'] ?? false,
          isVisitMissed: item['isVisitMissed'] ?? false,
          onWay: item['onWay'] ?? false,
          isRescheduled: item['isRescheduled'] ?? false,
          rescheduledAt: item['rescheduledAt'],
          visitCharge: (item['visit_charge'] ?? 0.0).toDouble(),
          treatmentPause: item['visitStatus'] ?? '',
          alerts: VisitAlerts(
            patientAlert: item['alerts']['patientAlert'] ?? false,
            visitAlert: item['alerts']['visitAlert'] ?? false,
            disciplineAlert: item['alerts']['disciplineAlert'] ?? false,
          ),
        ));
      }

      itemsData = PatientvisitListEmrModel(visits: listData);
    } else {
      debugPrint("patient visit list error: ${response.statusCode}");
      throw Exception('patient visit list: ${response.statusCode}');
    }

    return itemsData ?? PatientvisitListEmrModel(visits: []);
  } catch (e) {
    // The dashboard shows an error with Retry (and retries once on its own)
    // instead of "No visits found!" when the list could not be loaded.
    debugPrint("get patient visit error: $e");
    rethrow;
  }
}


/// Approve and Reject API

Future<ApiData> approveRejectVisit({
  required BuildContext context,
  required int visitId,
  required String rejectedReason,
  required bool isVisitAccepted,
}) async {
  try {
    var response = await Api(context).post(
      path: EMRDashboardRepo.rejectApproveVisit,
      data:{
        "visitId": visitId,
        "rejectedReason": rejectedReason,
        "isVisitAccepted": isVisitAccepted
      }
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
      );
    } else {
      print("Error Reject approve visit");
      return ApiData(
          statusCode: response.statusCode!,
          success: false,
          message: response.data['message']);
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
        statusCode: 404, success: false, message: friendlyApiError(e));}
}

/// Bulk Approve visits

Future<ApiData> bulkApproveVisits({
  required BuildContext context,
  required List<int> visitIds,
}) async {
  try {
    var response = await Api(context).post(
        path: EMRDashboardRepo.bulkApproveVisit,
        data:{
          "visitIds": visitIds
        }
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
      );
    } else {
      print("Error bulk approve visit");
      return ApiData(
          statusCode: response.statusCode!,
          success: false,
          message: response.data['message']);
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
        statusCode: 404, success: false, message: friendlyApiError(e));}
}

/// Start visit

Future<ApiData> patchStartVisit({
  required BuildContext context,
  required int visitId,
  required bool onWay,
  String? visitTypeData,
  bool? isLastVisit,
  String? lateStartReason,
}) async {
  try {
    var response = await Api(context).patch(
        path: EMRDashboardRepo.patientVisitById(visitId: visitId,),
        data: {
          "onWay": onWay,
          // The NOM/NOC answer; the server refuses an empty one.
          if (isLastVisit == true && (visitTypeData ?? '').isNotEmpty)
            "episodeEndType": visitTypeData,
          // Why a visit from an earlier day is started now.
          if ((lateStartReason ?? '').isNotEmpty)
            "lateStartReason": lateStartReason,
        }
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      print("patch start visit response: ${response.data}");
      var data = _vMap(response.data);
      if (!data.containsKey('patient_form_id') && data['data'] is Map) {
        data = _vMap(data['data']);
      }
      int ptId = _vInt(data['pt_id']);
      int ptFormId = _vInt(data['patient_form_id']);
      bool isVisitTypeSection =
          _vBool(_vMap(data['episodeStatus'])['requiresVisitTypeSelection']);
      bool isEpisodeEndDecision = _vBool(data['isSecondLastEpisodeVisit']);
      String lastVisitAssistant = _vStr(data['lastVisitPerformedBy']);
      List<int> pendingFormsIds = _vIntList(data['pendingAssistantFormIds']);
      print("isSecondLastEpisodeVisit: $isEpisodeEndDecision");
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
        ptFormId: ptFormId,
        ptId: ptId,
        visitTypeSelection: isVisitTypeSection,
        episodeEndDecision: isEpisodeEndDecision,
        pendingFormsIds: pendingFormsIds,
        lastVisitPerformedBy: lastVisitAssistant,
      );
    } else {
      print("Error Start visit");
      return ApiData(
          statusCode: response.statusCode!,
          success: false,
          message: _vApiMessage(response.data));
    }
  } on DioException catch (e) {
    // Dio throws on 4xx/5xx — show what the backend said, not a generic line.
    debugPrint('[START-VISIT] PATCH /patient-visits/$visitId '
        '${e.response?.statusCode}: ${e.response?.data}');
    return ApiData(
        statusCode: e.response?.statusCode ?? 500,
        success: false,
        message: _vApiMessage(e.response?.data));
  } catch (e, st) {
    debugPrint('[START-VISIT] PATCH /patient-visits/$visitId error: $e\n$st');
    return ApiData(
        statusCode: 404, success: false, message: friendlyApiError(e));}
}


Future<VisitPrefillByIdModel> getVisitDataUsingVisitId({
  required BuildContext context,
  required int visitId,
}) async {
  VisitPrefillByIdModel? itemsData;
  try {
    final response = await Api(context).get(
        path: EMRDashboardRepo.patientVisitById(visitId: visitId));

    if (response.statusCode == 200 || response.statusCode == 201) {
      // Some endpoints wrap the payload in { data: {...} }.
      Map<String, dynamic> data = _vMap(response.data);
      if (!data.containsKey('visitId') && data['data'] is Map) {
        data = _vMap(data['data']);
      }
      debugPrint('[START-VISIT] GET /patient-visits/$visitId keys: ${data.keys.toList()}');

      final patientData = _vMap(data['patient']);
      final employeeTypeData = data['employeeType'] is Map ? _vMap(data['employeeType']) : null;
      final employeeData = data['employee'] is Map ? _vMap(data['employee']) : null;

      itemsData = VisitPrefillByIdModel(
        remainingVisitsCount: _vInt(data['remainingVisitsCount']),
        episodeTriggerType: _vStr(data['episodeTriggerType']),
        daysToEpisodeEnd: _vInt(data['daysToEpisodeEnd']),
        lastVisitPerformedBy: _vStr(data['lastVisitPerformedBy']),
        pendingAssistantFormIds: _vIntList(data['pendingAssistantFormIds']),
        lastVisitIds: _vIntList(data['lastVisitIds']),
        isAttemptedVisit: _vBool(data['isAttemptedVisit']),
        isSecoundLastEpisodeVisit: _vBool(data['isSecondLastEpisodeVisit']),
        visitId: _vInt(data['visitId']),
        ptId: _vInt(data['pt_id']),
        employeeTypeId: _vInt(data['employeeTypeId']),
        employeeId: _vInt(data['employeeId']),
        visitType: _vInt(data['visitType']),
        visiteDateTimeFrom: _vStr(data['visiteDateTimeFrom']),
        visitDateTimeTo: _vStr(data['visitDateTimeTo']),
        isVisitCompleted: _vBool(data['isVisitCompleted']),
        isVisitMissed: _vBool(data['isVisitMissed']),
        onWay: _vBool(data['onWay']),
        recordTypeId: _vInt(data['recordTypeId']),
        inZone: _vBool(data['inZone']),
        isRescheduled: _vBool(data['isRescheduled']),
        rescheduledAt: _vStr(data['rescheduledAt']),
        rescheduleReasonId: _vInt(data['rescheduleReasonId']),
        visitPhotoUrl: _vStr(data['visitPhotoUrl']),
        employee: employeeData != null
            ? EmployeeModel(
          employeeId: _vInt(employeeData['employeeId']),
          code: _vStr(employeeData['code']),
          firstName: _vStr(employeeData['firstName']),
          lastName: _vStr(employeeData['lastName']),
          expertise: _vStr(employeeData['expertise']),
          gender: _vStr(employeeData['gender']),
          imgurl: _vStr(employeeData['imgurl']),
          regOfficId: _vStr(employeeData['regOfficId']),
          onboardingStatus: _vStr(employeeData['onboardingStatus']),
          userId: _vInt(employeeData['userId']),
          ssnNbr: _vStr(employeeData['SSNNbr']),
          address: _vStr(employeeData['address']),
          cityId: _vInt(employeeData['cityId']),
          dateOfBirth: _vStr(employeeData['dateOfBirth']),
          departmentId: _vInt(employeeData['departmentId']),
          emergencyContact: _vStr(employeeData['emergencyContact']),
          employeeTypeId: _vInt(employeeData['employeeTypeId']),
          employment: _vStr(employeeData['employment']),
          personalEmail: _vStr(employeeData['personalEmail']),
          primaryPhoneNbr: _vStr(employeeData['primaryPhoneNbr']),
          secondryPhoneNbr: _vStr(employeeData['secondryPhoneNbr']),
          service: _vStr(employeeData['service']),
          status: _vStr(employeeData['status']),
          workEmail: _vStr(employeeData['workEmail']),
          workPhoneNbr: _vStr(employeeData['workPhoneNbr']),
          companyId: _vInt(employeeData['companyId']),
          createdAt: _vStr(employeeData['createdAt']),
          resumeurl: _vStr(employeeData['resumeurl']),
          covreage: _vStr(employeeData['covreage']),
          approved: _vStrN(employeeData['approved']),
          terminationFlag: _vStrN(employeeData['terminationFlag']),
          zoneId: _vInt(employeeData['zoneId']),
          countryId: _vInt(employeeData['countryId']),
          checkDate: _vStr(employeeData['checkDate']),
          dateofResignation: _vStr(employeeData['dateofResignation']),
          dateofTermination: _vStr(employeeData['dateofTermination']),
          finalAddress: _vStr(employeeData['finalAddress']),
          finalPayCheck: _vDbl(employeeData['finalPayCheck']),
          grossPay: _vDbl(employeeData['grossPay']),
          materials: _vStr(employeeData['materials']),
          methods: _vStr(employeeData['methods']),
          netPay: _vDbl(employeeData['netPay']),
          reason: _vStr(employeeData['reason']),
          rehirable: _vStr(employeeData['rehirable']),
          type: _vStr(employeeData['type']),
          dateofHire: _vStr(employeeData['dateofHire']),
          position: _vStr(employeeData['position']),
          driverLicenceNbr: _vStr(employeeData['driverLicenceNbr']),
          race: _vStr(employeeData['race']),
          rating: _vStr(employeeData['rating']),
          signatureURL: _vStr(employeeData['signatureURL']),
          countyId: _vInt(employeeData['countyId']),
          active: _vBool(employeeData['active']),
          summary: _vStr(employeeData['summary']),
          documentName: _vStrN(employeeData['documentName']),
          documentUrl: _vStrN(employeeData['documentUrl']),
        )
            : null,
        typeOfVisitId: _vInt(data['typeOfVisitId']),
        typeOfVisitName: _vStr(data['typeOfVisitName']),
        employeeType:employeeTypeData != null ? EmployeePatientTypeModel(
          employeeTypeId: _vInt(employeeTypeData['employeeTypeId']),
          employeeType: _vStr(employeeTypeData['employeeType']),
          color: _vStr(employeeTypeData['color']),
          abbreviation: _vStr(employeeTypeData['abbreviation']),
          departmentId: _vInt(employeeTypeData['DepartmentId']),
          roleId: _vInt(employeeTypeData['roleId']),
          masterEmpTypeId: _vInt(employeeTypeData['masterEmpTypeId']),
          childEmpTypeId: _vIntList(employeeTypeData['childEmpTypeId']),
          templateIdSalaried: _vInt(employeeTypeData['templateId_salaried']),
          templateIdParttime: _vInt(employeeTypeData['templateId_parttime']),
          templateIdPerdiem: _vInt(employeeTypeData['templateId_perdiem']),
        ) : EmployeePatientTypeModel(
          employeeTypeId: 0,
          employeeType: '',
          color: '',
          abbreviation: '',
          departmentId: 0,
          roleId: 0,
          masterEmpTypeId: 0,
          childEmpTypeId: [],
          templateIdSalaried: 0,
          templateIdParttime: 0,
          templateIdPerdiem: 0,
        ),
        patient: PatientPrefillModel(
          ptId: _vInt(patientData['pt_id']),
          ptFirstName: _vStr(patientData['pt_first_name']),
          ptLastName: _vStr(patientData['pt_last_name']),
          ptContactNo: _vStr(patientData['pt_contact_no']),
          ptZipCode: _vStr(patientData['pt_zip_code']),
          ptChartNo: _vInt(patientData['pt_chart_no']),
          ptSummary: _vStr(patientData['pt_summary']),
          ptRefferalDate: _vStr(patientData['pt_refferal_date']),
          fkSrvId: _vInt(patientData['fk_srv_id']),
          fkPtPrimaryDiagnosis: _vInt(patientData['fk_pt_primary_diagnosis']),
          fkPtSecondaryDiagnosis: _vList(patientData['fk_pt_secondary_diagnosis']),
          fkPtRefferalSource: _vInt(patientData['fk_pt_refferal_source']),
          fkPtPcp: _vInt(patientData['fk_pt_pcp']),
          fkPtMarketer: _vInt(patientData['fk_pt_marketer']),
          fkPtDiscplines: _vIntList(patientData['fk_pt_discplines']),
          ptCoverageArea: _vInt(patientData['pt_coverage_area']),
          isIntake: _vBool(patientData['is_intake']),
          intakeTime: _vStr(patientData['intake_time']),
          isArchieved: _vBool(patientData['is_archieved']),
          archievedTime: _vStr(patientData['archieved_time']),
          createdAt: _vStr(patientData['created_at']),
          ptDateOfBirth: _vStr(patientData['pt_date_of_birth']),
          ptImgUrl: _vStr(patientData['pt_img_url']),
          fkEmpIdArchived: _vIntN(patientData['fk_emp_id_archived']),
          fkRptiId: _vInt(patientData['fk_rpti_id']),
          isSelfPay: _vBool(patientData['is_selfPay']),
          documentName: _vStr(patientData['document_name']),
          moveToScheduler: _vBool(patientData['moveToScheduler']),
          moveToSchedulerDatetime: _vStr(patientData['moveToSchedulerDatetime']),
          admitDateTime: _vStrN(patientData['admitDateTime']),
          isNonAdmit: _vBool(patientData['is_non_admit']),
          ptMRN: _vInt(patientData['pt_MRN']),
          ptSOCDate: _vStr(patientData['pt_SOC_date']),
          ptSOCStatus: _vBool(patientData['pt_SOC_status']),
          potentialDischargeDate: _vStr(patientData['potential_discharge_date']),
          ptAddress: _vStr(patientData['pt_address']),
          ptMedicalNote: _vStr(patientData['pt_medical_note']),
          isDemographicFilled: _vBool(patientData['is_demographic_filled']),
          isDocumentationUpload: _vBool(patientData['is_documentation_upload']),
          isInitialContactFilled: _vBool(patientData['is_initialContact_filled']),
          isOrdersFilled: _vBool(patientData['is_orders_filled']),
          isPhysicianFilled: _vBool(patientData['is_physician_filled']),
          isPrimaryInsuranceFilled: _vBool(patientData['is_primaryInsurance_filled']),
          companyId: _vInt(patientData['companyId']),
          genderId: _vInt(patientData['genderId']),
          potentialDuplicate: _vBool(patientData['potential_duplicate']),
          fkPatientStatusId: _vInt(patientData['fk_patientStatusId']),
          specialPrecautions: _vStr(patientData['specialPrecautions']),
          rehospitalizationRisk: _vStr(patientData['rehospitalizationRisk']),
        ),
      );
    } else {
      debugPrint("visit data error: ${response.statusCode}");
    }

    return itemsData ?? VisitPrefillByIdModel(
      remainingVisitsCount: 0,
      episodeTriggerType: '',
      daysToEpisodeEnd: 0,
      lastVisitIds: [],
      lastVisitPerformedBy: "",
      pendingAssistantFormIds: [],
      isSecoundLastEpisodeVisit: false,
      isAttemptedVisit: false,
      visitId: visitId, // keep the id so Start Visit still targets it
      ptId: 0,
      employeeTypeId: 0,
      employeeId: null,
      visitType: 0,
      visiteDateTimeFrom: '',
      visitDateTimeTo: '',
      isVisitCompleted: false,
      isVisitMissed: false,
      onWay: false,
      recordTypeId: null,
      inZone: false,
      isRescheduled: false,
      rescheduledAt: null,
      rescheduleReasonId: null,
      visitPhotoUrl: null,
      employee: null,
      typeOfVisitId: 0,
      typeOfVisitName: '',
      employeeType: EmployeePatientTypeModel(
        employeeTypeId: 0,
        employeeType: '',
        color: '',
        abbreviation: '',
        departmentId: 0,
        roleId: 0,
        masterEmpTypeId: 0,
        childEmpTypeId: [],
        templateIdSalaried: 0,
        templateIdParttime: 0,
        templateIdPerdiem: 0,
      ),
      patient: PatientPrefillModel(
        ptId: 0,
        ptFirstName: '',
        ptLastName: '',
        ptContactNo: '',
        ptZipCode: '',
        ptChartNo: 0,
        ptSummary: '',
        ptRefferalDate: '',
        fkSrvId: 0,
        fkPtPrimaryDiagnosis: 0,
        fkPtSecondaryDiagnosis: [],
        fkPtRefferalSource: 0,
        fkPtPcp: 0,
        fkPtMarketer: 0,
        fkPtDiscplines: [],
        ptCoverageArea: 0,
        isIntake: false,
        intakeTime: '',
        isArchieved: false,
        archievedTime: null,
        createdAt: '',
        ptDateOfBirth: '',
        ptImgUrl: '',
        fkEmpIdArchived: null,
        fkRptiId: 0,
        isSelfPay: false,
        documentName: '',
        moveToScheduler: false,
        moveToSchedulerDatetime: '',
        admitDateTime: null,
        isNonAdmit: false,
        ptMRN: 0,
        ptSOCDate: '',
        ptSOCStatus: false,
        potentialDischargeDate: '',
        ptAddress: '',
        ptMedicalNote: '',
        isDemographicFilled: false,
        isDocumentationUpload: false,
        isInitialContactFilled: false,
        isOrdersFilled: false,
        isPhysicianFilled: false,
        isPrimaryInsuranceFilled: false,
        companyId: 0,
        genderId: 0,
        potentialDuplicate: false,
        fkPatientStatusId: null,
        specialPrecautions: '',
        rehospitalizationRisk: '',
      ),
    );
  } catch (e, st) {
    debugPrint("[START-VISIT] get visit data error for $visitId: $e\n$st");
    return VisitPrefillByIdModel(
      remainingVisitsCount: 0,
      episodeTriggerType: '',
      daysToEpisodeEnd: 0,
      lastVisitIds: [],
      lastVisitPerformedBy: "",
      pendingAssistantFormIds: [],
      isSecoundLastEpisodeVisit: false,
      isAttemptedVisit: false,
      visitId: visitId, // keep the id so Start Visit still targets it
      ptId: 0,
      employeeTypeId: 0,
      employeeId: null,
      visitType: 0,
      visiteDateTimeFrom: '',
      visitDateTimeTo: '',
      isVisitCompleted: false,
      isVisitMissed: false,
      onWay: false,
      recordTypeId: null,
      inZone: false,
      isRescheduled: false,
      rescheduledAt: null,
      rescheduleReasonId: null,
      visitPhotoUrl: null,
      employee: null,
      typeOfVisitId: 0,
      typeOfVisitName: '',
      employeeType: EmployeePatientTypeModel(
        employeeTypeId: 0,
        employeeType: '',
        color: '',
        abbreviation: '',
        departmentId: 0,
        roleId: 0,
        masterEmpTypeId: 0,
        childEmpTypeId: [],
        templateIdSalaried: 0,
        templateIdParttime: 0,
        templateIdPerdiem: 0,
      ),
      patient: PatientPrefillModel(
        ptId: 0,
        ptFirstName: '',
        ptLastName: '',
        ptContactNo: '',
        ptZipCode: '',
        ptChartNo: 0,
        ptSummary: '',
        ptRefferalDate: '',
        fkSrvId: 0,
        fkPtPrimaryDiagnosis: 0,
        fkPtSecondaryDiagnosis: [],
        fkPtRefferalSource: 0,
        fkPtPcp: 0,
        fkPtMarketer: 0,
        fkPtDiscplines: [],
        ptCoverageArea: 0,
        isIntake: false,
        intakeTime: '',
        isArchieved: false,
        archievedTime: null,
        createdAt: '',
        ptDateOfBirth: '',
        ptImgUrl: '',
        fkEmpIdArchived: null,
        fkRptiId: 0,
        isSelfPay: false,
        documentName: '',
        moveToScheduler: false,
        moveToSchedulerDatetime: '',
        admitDateTime: null,
        isNonAdmit: false,
        ptMRN: 0,
        ptSOCDate: '',
        ptSOCStatus: false,
        potentialDischargeDate: '',
        ptAddress: '',
        ptMedicalNote: '',
        isDemographicFilled: false,
        isDocumentationUpload: false,
        isInitialContactFilled: false,
        isOrdersFilled: false,
        isPhysicianFilled: false,
        isPrimaryInsuranceFilled: false,
        companyId: 0,
        genderId: 0,
        potentialDuplicate: false,
        fkPatientStatusId: null,
        specialPrecautions: '',
        rehospitalizationRisk: '',
      ),
    );
  }
}

/// Mark missed visit

Future<ApiData> patchMissedVisitVisit({
  required BuildContext context,
  required int visitId,
  required String reason,
  required bool isAttemptedVisit,
  required String photoUrl,
  required List<String> actionsTaken,
  required String notificationDate,
  required String notificationTime,
  required List<String> individualsNotified,
  required List<String> notificationMethods,
}) async {
  try {
    print("::::${reason}");
    print("::::${isAttemptedVisit}");
    print("::::${photoUrl}");
    print("::::${actionsTaken}");
    print("::::${notificationDate}");
    print("::::${notificationTime}");
    print("::::${individualsNotified}");
    print("::::${notificationMethods}");
    var response = await Api(context).patch(
        path: EMRDashboardRepo.patientMissedVisit(visitId: visitId),
        data:{
          "reason": reason,
          "isAttemptedVisit": isAttemptedVisit,
          "photoUrl": photoUrl.isEmpty ? "--" : photoUrl,
          "actionsTaken": actionsTaken,
          "notificationDate": notificationDate,
          "notificationTime": notificationTime,
          "individualsNotified": individualsNotified,
          "notificationMethods": notificationMethods
        }
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
      );
    } else {
      print("Error missed visit patch");
      return ApiData(
          statusCode: response.statusCode!,
          success: false,
          message: response.data['message']);
    }
  } catch (e) {
    print("Error $e");
    return ApiData(
        statusCode: 404, success: false, message: friendlyApiError(e));}
}


Future<ApiData> patchTreatmentPauseVisit({
  required BuildContext context,
  required int id,
  required bool treatmentPause,

}) async {
  try {
    var response = await Api(context).patch(
      path: EMRDashboardRepo.pauseTreatmentVisit(visitId: id),
      data: {
        "treatment_pause": treatmentPause,
      },
    );

    print('treatment pause: $response');
    if (response.statusCode == 200 || response.statusCode == 201) {
      var data = response.data;
      var pauseEpisodeEnd = data['requiresEpisodeEndDecision'] ?? false;
      var lastVisitId = data['lastVisitId'] ?? 0;
      var secoundLastVisitId = data['secondLastVisitId'] ?? 0;
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
        pauseEpisodeEnd: pauseEpisodeEnd,
        pauseLastVisitId: lastVisitId,
        pauseSecoundVisitId: secoundLastVisitId,
      );
    } else {
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: _vApiMessage(response.data),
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

Future<ApiData> patchRecertVisit({
  required BuildContext context,
  required int id,
  required String decision,

}) async {
  try {
    var response = await Api(context).patch(
      path: EMRDashboardRepo.recertDecisionVisit(visitId: id),
      data: {
        "decision": decision,
      },
    );

    print('decision: $response');
    if (response.statusCode == 200 || response.statusCode == 201) {
      return ApiData(
        statusCode: response.statusCode!,
        success: true,
        message: response.statusMessage!,
      );
    } else {
      return ApiData(
        statusCode: response.statusCode!,
        success: false,
        message: _vApiMessage(response.data),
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


Future<List<PendingReviewAssistanceForm>> getEmrPendingReviewForm({
  required BuildContext context,
  required int patientId,
}) async {
  List<PendingReviewAssistanceForm> itemsData = [];
  try {
    final response = await Api(context).get(
        path: EMRDashboardRepo.getPatientFormReview(patientId: patientId));

    if (response.statusCode == 200 || response.statusCode == 201) {
      for (var item in response.data) {
        itemsData.add(PendingReviewAssistanceForm(
          visitId: item['visitId'] ?? 0,
          patientFormId: item['patientFormId'] ?? 0,
          patientId: item['patientId'] ?? 0,
          formId: item['formId'] ?? 0,
          formName: item['formName'] ?? '',
          assistantEmployeeId: item['assistantEmployeeId'] ?? 0,
          assistantName: item['assistantName'] ?? '',
          assistantImage: item['assistantImage'] ?? '',
          assistantEmployeeType: item['assistantEmployeeType'] ?? '',
          assistantEmployeeTypeAbbreviation: item['assistantEmployeeTypeAbbreviation'] ?? '',
        ));
      }

      return itemsData;
    } else {
      debugPrint("patient visit list error: ${response.statusCode}");
    }

    return itemsData;
  } catch (e) {
    debugPrint("get patient visit error: $e");
    return itemsData;
  }
}

// ── Tolerant readers for the visit-by-id responses ──────────────────────────
// The backend sometimes sends numbers as strings (or the reverse); a single
// strict cast used to throw and blank the whole Start Visit popup.
Map<String, dynamic> _vMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
int? _vIntN(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  return int.tryParse(v.toString()) ?? double.tryParse(v.toString())?.toInt();
}
int _vInt(dynamic v) => _vIntN(v) ?? 0;
double _vDbl(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
String? _vStrN(dynamic v) => v?.toString();
String _vStr(dynamic v) => v == null ? '' : v.toString();
bool _vBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return false;
}
List<dynamic> _vList(dynamic v) => v is List ? List<dynamic>.from(v) : [];
List<int> _vIntList(dynamic v) => v is List
    ? v.map((e) => e is Map ? _vIntN(e['id'] ?? e['patientFormId']) : _vIntN(e)).whereType<int>().toList()
    : <int>[];

String _vApiMessage(dynamic body) {
  if (body is Map) {
    final m = body['message'] ?? body['error'];
    if (m is List && m.isNotEmpty) return m.join('\n');
    if (m != null && m.toString().trim().isNotEmpty) return m.toString();
  }
  return AppString.somethingWentWrong;
}
