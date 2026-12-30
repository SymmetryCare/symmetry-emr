import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/submit_warnings_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';


import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';
import 'package:flutter/cupertino.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/advance_beneficiary_notice_of_non_coverage/form_data_advance_beneficiary_notice_of_non_coverage.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/care_coordination_note/form_data_care_coordination_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/cornell_scale/form_data_cornell_scale.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/employee_incident_report/form_data_employee_incident_report.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/home_health_change_of_care_notice/form_data_home_health_change_of_care_notice.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/medication_profile/form_data_medication_profile.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/notice_of_medicare_non_coverage/form_data_notice_of_medicare_non_coverage.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/home_health_aide_care_plan/form_data_home_health_aide_care_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/nutritional_assessment_and_service_plan/form_data_nutritional_assessment_and_service_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/medical_social_services_evaluation/form_data_medical_social_services_evaluation.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/occupational_therapy_reassesmenrt/form_data_occupational_therapy_reassessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/ot_evaluation/form_data_ot_evaluation.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/oxygen_safety_assessment/form_data_oxygen_safety_assessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/patient_incident_report/form_data_patient_incident_report.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physical_therapy_reassessment/form_data_physical_therapy_reassessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/skilled_nursing_evaluation/form_data_skilled_nursing_evaluation.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/speech_therapy_reassessment/form_data_speech_therapy_reassessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/st_eval/form_data_st_evaluation.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/supervisory_note/form_data_supervisory_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_discharge/form_data_ot_discharge.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_discharge_non_visit/form_data_ot_discharge_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_other_follow_up/form_data_ot_other_follow_up.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_recert/form_data_ot_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_roc_recert/form_data_ot_roc_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_resumption_of_care/form_data_ot_resumption_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_ot_start_of_care/form_data_ot_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_discharge/form_data_pt_discharge.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_discharge_non_visit/form_data_pt_discharge_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_resumption_of_care/form_data_pt_resumption_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_recert/form_data_pt_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_roc_recert/form_data_pt_roc_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_start_of_care/form_data_pt_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_pt_other_follow_up/form_data_pt_other_follow_up.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_discharge/form_data_rn_discharge.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_other_follow_up/form_data_other_follow_up.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_recert/form_data_rn_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_resumption_of_care/form_data_rn_resumption.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_roc_recert/form_data_rn_roc_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/form_data_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_discharge/form_data_st_discharge.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_recert/form_data_st_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_resumption_of_care/form_data_st_resumption_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_roc_recert/form_data_st_roc_recert.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_start_of_care/form_data_st_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_other_follow_up/form_data_st_other_follow_up.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_transfer_death/form_data_st_transfer_death.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/home_health_aide_visit_note/form_data_home_health_aide_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/medical_social_services_visit_note/form_data_medical_social_services_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/speech_therapy_missed_visit_note/form_data_speech_therapy_missed_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/home_health_aide_missed_visit_note/form_data_home_health_aide_missed_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/medical_social_services_missed_visit_note/form_data_medical_social_services_missed_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/occupational_therapy_discharge_summary_non_visit/form_data_occupational_therapy_discharge_summary_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/medical_social_services_discharge_summary_non_visit/form_data_medical_social_services_discharge_summary_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/occupational_therapy_discharge_visit_note/form_data_occupational_therapy_discharge_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/occupational_therapy_missed_visit_note/form_data_occupational_therapy_missed_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/occupational_therapy_visit_note/form_data_occupational_therapy_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/physical_therapy_discharge_visit_note/form_data_physical_therapy_discharge_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/physical_therapy_visit_note/form_data_physical_therapy_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/skilled_nursing_discharge_summary_non_visit/form_data_skilled_nursing_discharge_summary_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/physical_therapy_discharge_summary_non_visit/form_data_physical_therapy_discharge_summary_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/skilled_nursing_discharge_visit_note/form_data_skilled_nursing_discharge_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/skilled_nursing_patient_missed_visit/form_data_skilled_nursing_patient_missed_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/speech_therapy_discharge_summary_non_visit/form_data_speech_therapy_discharge_summary_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/speech_therapy_discharge_visit_note/form_data_speech_therapy_discharge_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/speech_therapy_visit_note/form_data_speech_therapy_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_chart.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/repository/form_builder_repository.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/case_conference/form_data_case_conference.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/infection_identification_report/form_data_infection_identification_report.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/kaiser_notice_of_medicare_non_coverage/form_data_kaiser_notice_of_medicare_non_coverage.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physical_therapy_evaluation/form_data_physical_therapy_evaluation.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_dme_request_order/form_data_physician_dme_request.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_discharge_non_visit/form_data_rn_discharge_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_discharge_non_visit/form_data_st_discharge_non_visit.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/medical_social_services_discharge_visit_note/form_data_medical_social_services_discharge_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/physical_therapy_missed_visit_note/form_data_physical_therapy_missed_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/visit_note/skilled_nursing_visit_note/form_data_skilled_nursing_visit_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/employee_type.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/question_markup_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/option_data_model.dart';

// Other imports
class FormBuilderManager {
  List<OptionDataModel> getOptions(List data) {
    List<OptionDataModel> dataSet = [];
    for (var element in data) {
      dataSet.add(OptionDataModel.fromJson(element, AnswerType.none));
    }
    return dataSet;
  }

  Future<Map<String, dynamic>> getPatientFormByPatientFormID(
      BuildContext context,
      {required patientFormId, int? subFormId}) async {
    List<QuestionDataModel> itemsList = [];
    Map<String, dynamic> commentUsers = {};
    try {
      final response = await Api(context).get(
          path: FormBuilderRepository.getPatientFormByPatientFormIDWithSub(
              patientFormID: patientFormId, subFormID: subFormId!));
      if (response.statusCode == 200 || response.statusCode == 201) {
        for (var item in response.data['data']["questions"]) {
          try {
            itemsList.add(QuestionDataModel.fromJson(item));
          } catch (e) {
            print(e);
          }
        }
        final rawCommentUsers = response.data['comment_users'];
        if (rawCommentUsers is Map) {
          rawCommentUsers.forEach((key, value) {
            if (value is Map) {
              commentUsers[key.toString()] = Map<String, dynamic>.from(value);
            }
          });
        }
      } else {
        print('Api Error');
      }
      return {"questions": itemsList, "commentUsers": commentUsers};
    } catch (e) {
      print("Error $e");
      return {"questions": itemsList, "commentUsers": commentUsers};
    }
  }

  ///ADD Patient Answers Patch API
  Future<ApiData> addPatientFormAnswer(
    BuildContext context,
    List<Map> answers,
  ) async {
    try {
      var response = await Api(context).patchList(
        path: FormBuilderRepository.patientFormAnswer,
        data: answers,
      );
      // print(response);
      if (response.statusCode == 200 || response.statusCode == 201) {
        // orgDocumentGet(context);
        return ApiData(
            statusCode: response.statusCode!,
            success: true,
            data: response.data,
            message: response.statusMessage!);
      } else {
        print("Error 1");
        return ApiData(
            statusCode: response.statusCode!,
            success: false,
            message: response.data['message']);
      }
    } catch (e) {
      print("Error $e");
      return ApiData(
          statusCode: 404,
          success: false,
          message: friendlyApiError(e));
    }
  }

  Future<ApiData> patchIsAssistantFormReview({
    required BuildContext context,
    required int visitId,
    required int patientFormId,
  }) async {
    try {
      var response = await Api(context).patchNoRequest(
        path: FormBuilderRepository.patchIsAssistantForm(visitId: visitId.toString(), formId: patientFormId.toString()),
      );
      // print(response);
      if (response.statusCode == 200 || response.statusCode == 201) {
        var data = response.data;
        final supervisoryNoteFormID = data["supervisoryNote"]['patient_form_id'] ?? 0;
        // orgDocumentGet(context);
        return ApiData(
            statusCode: response.statusCode!,
            success: true,
            message: response.statusMessage!,
            supervisoryNoteFormID:  supervisoryNoteFormID);
      } else {
        print("Error 1");
        return ApiData(
            statusCode: response.statusCode!,
            success: false,
            message: response.statusMessage!);
      }
    } catch (e) {
      print("Error $e");
      return ApiData(
          statusCode: 505,
          success: false,
          message: friendlyApiError(e));
    }
  }

  Future<ApiData> patchPatientFormRestart(
      BuildContext context,
      int patientFormId,
      ) async {
    try {
      var response = await Api(context).patchNoRequest(
        path: FormBuilderRepository.patchRestartForm(patientFormId: patientFormId),
      );
      // print(response);
      if (response.statusCode == 200 || response.statusCode == 201) {
        // orgDocumentGet(context);
        return ApiData(
            statusCode: response.statusCode!,
            success: true,
            data: response.data,
            message: response.statusMessage!);
      } else {
        print("Error 1");
        return ApiData(
            statusCode: response.statusCode!,
            success: false,
            message: response.data['message']);
      }
    } catch (e) {
      print("Error $e");
      return ApiData(
          statusCode: 404,
          success: false,
          message: friendlyApiError(e));
    }
  }

  /// GET all patient referrels
  Future<Map<String, dynamic>> getAllPatientReferral(
    BuildContext context, {
    required int page,
    required int perPage,
    String? patientName,
  }) async {
    try {
      var response = await Api(context).post(
        path: FormBuilderRepository.patientReferralList,
        data: {
          "page": page,
          "records": perPage,
          if (patientName != null && patientName.isNotEmpty)
            "search": patientName,
        },
      );
      final List list = response.data['patientReferrals'];
      // print(list.runtimeType);
      if (response.statusCode == 201) {
        return {
          "patients": ChartPatientReferral.fromJsonList(list),
          "nextPageAvailable": page * perPage < response.data['meta']['total'],
        };
      } else {
        print("Error 1");
        return {
          "patients": [],
          "nextPageAvailable": false,
        };
      }
    } catch (e) {
      print("Error $e");
      return {
        "patients": [],
        "nextPageAvailable": false,
      };
    }
  }

  /// Save Patient Form Answer
  Future<bool> savePatientForm(
    BuildContext context, {
    required int patientFormID,
    required Map<String, dynamic> formData,
  }) async {
    // The answers being saved: once the save succeeds, Back / the top menu
    // no longer ask "Leave this form?" for them.
    FormBuilderProvider? formProvider;
    try {
      formProvider = Provider.of<FormBuilderProvider>(context, listen: false);
    } catch (_) {}
    final sentAnswers = formProvider?.takeSnapshot();
    try {
      print('Raw seleted form data: $formData');
      var response = await Api(context).post(
        path: FormBuilderRepository.getPatientFormByPatientFormID(
            patientFormID: patientFormID),
        data: formData,
      );
      if (response.statusCode == 201) {
        print('Raw seleted form response: ${response.toString()}');
        if (sentAnswers != null) formProvider?.markClean(sentAnswers);
        return true;
      } else {
        print("Error 1");
        return false;
      }
    } catch (e) {
      print("Error $e");
      return false;
    }
  }

  /// Autosave (task 4.1): saves one section's answers as a draft. Required
  /// answers may be empty; the form's status does not change and nothing is
  /// sent anywhere. Null once saved, else a message to show.
  Future<String?> saveDraft(
    BuildContext context, {
    required int patientFormID,
    required int subFormDataId,
    required List<Map<String, dynamic>> questions,
  }) async {
    try {
      final response = await Api(context).post(
        path: FormBuilderRepository.getPatientFormByPatientFormID(patientFormID: patientFormID),
        data: {
          'subFormDataId': subFormDataId,
          'draft': true,
          'data': {'questions': questions},
        },
      );
      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 300) return null;
      return friendlyStatusError(code, response.data, fallback: 'The form could not be saved.');
    } catch (e) {
      return friendlyApiError(e, fallback: 'The form could not be saved. Check your connection.');
    }
  }

  /// What to warn about before Submit (GET /patient-form/:id/submit-warnings).
  /// None when there is nothing, or when the server can't be asked (Submit
  /// itself still answers 409 for what the agency blocks).
  Future<SubmitChecks> getSubmitWarnings(
    BuildContext context, {
    required int patientFormID,
  }) async {
    try {
      final response = await Api(context).get(
        path:
            '${FormBuilderRepository.getPatientFormByPatientFormID(patientFormID: patientFormID)}/submit-warnings',
      );
      return response.statusCode == 200 ? SubmitChecks.fromJson(response.data) : SubmitChecks.none;
    } catch (e) {
      return SubmitChecks.none;
    }
  }

  /// Patch
  Future<ApiData> patchPatientForm(
      BuildContext context, {
        required int patientFormID,
       required String formData,
        bool? isFaceToFace,
        String? note,
      }) async {
    try {
      print('Raw seleted form data: $formData');
      var response = await Api(context).patch(
        path: FormBuilderRepository.getPatientFormByPatientFormID(
            patientFormID: patientFormID),
        data: {
          "status" : formData,
          if (isFaceToFace == true) "face_to_face": isFaceToFace,
          if (note != null) "note": note,
        },
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        print('Raw seleted form response: ${response.toString()}');
        var data = response.data;
        final nextFormId = data['nextPatientFormId']?? 0;
        final nextFormNameString = data['nextFormName'] ?? "";
        return ApiData(
            statusCode: response.statusCode!,
            success: true,
            message: response.statusMessage!,
            nextPatientFormId: nextFormId,
            nextFormName: nextFormNameString);
      } else {
        print("Error 1");
        return ApiData(
            statusCode: response.statusCode!,
            success: false,
            message: response.statusMessage!);
      }
    } catch (e) {
      print("Error $e");
      return ApiData(
          statusCode: 505,
          success: false,
          message: friendlyApiError(e));
    }
  }

  ///Upload Signatures
  Future<String?> uploadFiles(
    BuildContext context, {
    required formData,
  }) async {
    try {
      var response = await Api(context).postWithFormData(
        path: FormBuilderRepository.uploadFile,
        formData: formData,
      );
      print(response);
      if (response.statusCode == 201) {
        return response.data['url'];
      } else {
        print("Error 1");
        return null;
      }
    } catch (e) {
      print("Error $e");
      return null;
    }
  }

  ///Delete Signatures
  Future<void> deleteFiles(
    BuildContext context, {
    required String url,
  }) async {
    try {
      var response = await Api(context).deleteWithData(
        path: FormBuilderRepository.deleteFile,
        data: {"url": url},
      );
      if (response.statusCode == 200) {
        print('Image Deleted');
        //Deleted Succesfully
      } else {
        print("Error 1");
      }
    } catch (e) {
      print("Error $e");
    }
  }

  ///get patient-referral API
  Future<ChartPatientReferral?> getPatientReferral(BuildContext context,
      {required referralID}) async {
    try {
      final response = await Api(context).get(
          path:
              FormBuilderRepository.getPatientReferral(referralID: referralID));
      if (response.statusCode == 200) {
        // print(response.data);
        return ChartPatientReferral.fromJson(response.data);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  /// Get All Forms
  Future<List<PatientForm>> getAllFormsData(BuildContext context) async {
    try {
      final response =
          await Api(context).get(path: FormBuilderRepository.getAllForms);
      if (response.statusCode == 200) {
        return PatientForm.fromJsonList(response.data);
      } else {
        print('Api Error');
        return [];
      }
    } catch (e) {
      print("Error $e");
      return [];
    }
  }


/// Get All Charts of Patient
  Future<List<PatientChart>> getPatientCharts(BuildContext context, {required int patientId}) async {
    try {
      final response =
          await Api(context).get(path: FormBuilderRepository.getPatientCharts(patientId: patientId));
      if (response.statusCode == 200) {
        return PatientChart.listFromJson(response.data);
      } else {
        print('Api Error');
        return [];
      }
    } catch (e) {
      print("Error $e");
      return [];
    }
  }

  /// Get All SubForms
  Future<List<PatientSubForm>> getAllSubFormsData(BuildContext context) async {
    try {
      final response =
          await Api(context).get(path: FormBuilderRepository.getAllSubForms);
      if (response.statusCode == 200) {
        return PatientSubForm.fromJsonList(response.data);
      } else {
        print('Api Error');
        return [];
      }
    } catch (e) {
      print("Error $e");
      return [];
    }
  }

  /// Get All INIT Forms Data
  Future<Map<String, dynamic>> getInitFormData(BuildContext context,
      {required int patientID,
      required int chartID,
      required int episodeID}) async {
    try {
      final response = await Api(context).get(
        path: FormBuilderRepository.getPatientFormByPatientID(
          patientID: patientID,
          chartID: chartID,
          episodeID: episodeID,
        ),
      );
      if (response.statusCode == 200) {
        final List<PatientForm> filledForms = [];
        for (int i = 0; i < response.data['filled'].length; i++) {
          final formData = response.data['filled'][i];
          filledForms.add(
            PatientForm.fromJson(
              formData,
            ),
          );
        }
        final List<PatientForm> unfilledForms = [];
        for (int i = 0; i < response.data['unfilled'].length; i++) {
          final formData = response.data['unfilled'][i];
          unfilledForms.add(
            PatientForm.fromJson(
              formData,
            ),
          );
        }
        return {
          "filled": filledForms,
          "unfilled": unfilledForms,
        };
      } else {
        print('Api Error');
        return {};
      }
    } catch (e) {
      print("Error $e");
      return {};
    }
  }

  /// fetch episode dropdown
  Future<List<PatentDataEpisode>> getEpisodeDropdown(BuildContext context,
      {required int patientID,
        }) async {
    List<PatentDataEpisode> itemData = [];
    try {
      final response = await Api(context).get(
        path: FormBuilderRepository.getPatientEpisodeDropdown(
          patientId: patientID,

        ),
      );
      if (response.statusCode == 200 || response.statusCode == 201 || response.statusCode == 304) {
        for(var item in response.data){
          itemData.add(PatentDataEpisode(
              ptEpisodeId: item['pt_episodeId'] ?? 0,
              episodeId: item['episode_id'] ?? 0,
              chartId: item['chart_id'] ?? 0,
              label: item['label'] ?? '',
              episodeFrom: item['episodeFrom'] ?? '',
              episodeTo: item['episodeTo'] ?? '',
              pt_id: item['pt_id'] ?? 0));
        }
        return itemData;
      } else {
        print('Api Error');
        return itemData;
      }
    } catch (e) {
      print("Error $e");
      return itemData;
    }
  }

  /// POST Init Form
  Future<PatientForm?> initPatientForm(
    BuildContext context, {
    required int patientID,
    required int chartID,
    required int episodeID,
    required int formID,
  }) async {
    try {
      var response = await Api(context).post(
        path: FormBuilderRepository.initPatientForm,
        data: {
          "patient_id": patientID,
          "formId": formID,
          "chart_id": chartID,
          "episode_id": episodeID
        },
      );
      // print(list.runtimeType);
      if (response.statusCode == 201) {
        return PatientForm.fromJson(response.data);
      } else {
        print("Error 1");
        return null;
      }
    } catch (e) {
      print("Error $e");
      return null;
    }
  }

  /// GET the forms the clinician may start from Patient Chart > Patient
  /// Forms, by discipline. Null when the call fails.
  Future<NewFormsMenu?> getNewFormsMenu(BuildContext context) async {
    try {
      final response = await Api(context).get(path: FormBuilderRepository.newFormsMenu);
      if (response.statusCode == 200) return NewFormsMenu.fromJson(response.data);
      return null;
    } catch (e) {
      debugPrint('getNewFormsMenu: $e');
      return null;
    }
  }

  /// POST Init a new form from Patient Chart > Patient Forms: always a new
  /// form, its first section filled from the chart. Answers its
  /// patient_form_id, or null when it could not be started.
  Future<int?> startNewPatientForm(
    BuildContext context, {
    required int patientID,
    required int chartID,
    required int episodeID,
    required int formID,
    int? visitId,
  }) async {
    try {
      final response = await Api(context).post(
        path: FormBuilderRepository.initPatientForm,
        data: {
          "patient_id": patientID,
          "formId": formID,
          "chart_id": chartID,
          "episode_id": episodeID,
          "newForm": true,
          if (visitId != null && visitId > 0) "visitId": visitId,
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final id = response.data is Map ? response.data['patient_form_id'] : null;
        final n = id is int ? id : int.tryParse('$id');
        return n != null && n > 0 ? n : null;
      }
      return null;
    } catch (e) {
      debugPrint('startNewPatientForm: $e');
      return null;
    }
  }

  /// GET Question Markup
  Future<QuestionMarkup?> getQuestionMarkupByCode(
    BuildContext context, {
    required String questionCode,
  }) async {
    try {
      var response = await Api(context).get(
        path: FormBuilderRepository.getQuestionMarkupByCode(code: questionCode),
      );
      // print(list.runtimeType);
      if (response.statusCode == 200) {
        return QuestionMarkup.fromJson(response.data['data']);
      } else {
        print("Error 1");
        return null;
      }
    } catch (e) {
      print("Error $e");
      return null;
    }
  }

  ///GET Employee Types By Department 1
  Future<List<EmployeeType>> getEmployeeTypesByDepartment1(
    BuildContext context,
  ) async {
    try {
      var response = await Api(context).get(
        path: FormBuilderRepository.getEmployeeTypeByDepartment1,
      );
      // print(list.runtimeType);
      if (response.statusCode == 200) {
        return EmployeeType.fromJsonList(response.data);
      } else {
        print("Error 1");
        return [];
      }
    } catch (e) {
      print("Error $e");
      return [];
    }
  }

  /// ==================== FOR LOCAL DEVELOPMENT USE ONLY =====================
  ///
  Future<List<QuestionDataModel>> getDummyDataPatientFormByID(
      BuildContext context,
      {required patientId,
      required formId}) async {
    List<QuestionDataModel> itemsList = [];
    try {
      for (var item in (formMapper[formId]?[patientId]?['questions'] ?? [])) {
        // print(item);
        try {
          itemsList.add(
            QuestionDataModel.fromJson(item),
          );
        } catch (e) {
          print('\x1B[31m[ERROR] Something went wrong!\x1B[0m');
          print(e);
        }
      }
      // print("Response:::::${response}");

      return itemsList;
    } catch (e) {
      print("Errorssss $e");
      return itemsList;
    }
  }

  Future<String> getFormTitle({required patientId, required formId}) async {
    try {
      return formMapper[formId]?[patientId]?['title'] ?? " dd";
    } catch (e) {
      print("Error $e");
      return "";
    }
  }

  Future<String> getFormTemplateName(
      {required patientId, required formId}) async {
    try {
      return formMapper[formId]?[patientId]?['template_name'] ?? " ee";
    } catch (e) {
      print("Error $e");
      return "";
    }
  }

  Future<int> getColumns({required patientId, required formId}) async {
    try {
      return 2;
    } catch (e) {
      print("Error $e");
      return 2;
    }
  }

  Future<ApiData> patchAssignPhysicianOrderForm(
      BuildContext context, {
        required int patientFormID,
      }) async {
    try {
      var response = await Api(context).post(
        path: FormBuilderRepository.patchPhysicianOrder(
            patientFormId: patientFormID), data: {},

      );
      if (response.statusCode == 201) {
        return ApiData(
            statusCode: response.statusCode!,
            success: true,
            message: response.statusMessage!);
      } else {
        print("Error 1");
        return ApiData(
            statusCode: response.statusCode!,
            success: false,
            message: response.statusMessage!);
      }
    } catch (e) {
      print("Error $e");
      return ApiData(
          statusCode: 500,
          success: true,
          message: friendlyApiError(e));
    }
  }

  /// =============================== Till Here ================================
}

Map<int, Map> formMapper = {
  // Start Of Care
  1: FormDataStartOfCare.rnSocDrawerItems,
  2: FormDataPTStartOfCare.ptSocDrawerItems,
  3: FormDataOTStartOfCare.otSocDrawerItems,
  4: FormDataSTStartOfCare.stSocDrawerItems,
  5: FormDataSTTransferDeath.stTransferDeathDrawerItems,
  // ROC
  6: FormDataRnResumption.rnRocDrawerItems,
  7: FormDataPTResumptionOfCare.ptRocDrawerItems,
  8: FormDataOtResumptionOfCare.otROCDrawerItems,
  9: FormDataStResumptionOfCare.stROCDrawerItems,
  // ROC RECERT
  10: FormDataRnRocRecert.rnRocRecertDrawerItems,
  11: FormDataPTRocRecert.ptRocRecertDrawerItems,
  12: FormDataOTRocRecert.otRocRecertDrawerItems,
  13: FormDataSTRocRecert.stRocRecertDrawerItems,
  // DISCHARGE NON VISIT
  14: FormDataRnDischargeNonVisit.rnDischargeNonVisitDrawerItems,
  15: FormDataPtDischargeNonVisit.ptDischargeNonVisitDrawerItems,
  16: FormDataOTDischargeNonVisit.otDischargeNonVisitDrawerItems,
  17: FormDataStDischargeNonVisit.stDischargeNonVisitDrawerItems,
  18: FormDataSkilledNursingDischargeSummaryNonVisit
      .skilledNursingDischargeSummaryNonVisitDrawerItems,
  19: FormDataPhysicalTherapyDischargeSummaryNonVisit.drawerItems,
  20: FormDataOccupationalTherapyDischargeSummaryNonVisit.drawerItems,
  21: FormDataSpeechTherapyDischargeSummaryNonVisit
      .speechTherapyDischargeSummaryNonVisitDrawerItems,
  22: FormDataMedicalSocialServicesDischargeSummaryNonVisit
      .medicalSocialServicesDischargeSummaryNonVisitDrawerItems,
  23: FormDataHomeHealthAideCarePlan.drawerItems,
  24: FormDataSkilledNursingPatientMissedVisit.drawerItems,
  25: FormDataPhysicalTherapyMissedVisitNote.drawerItems,
  26: FormDataOccupationalTherapyMissedVisitNote.drawerItems,
  27: FormDataSpeechTherapyMissedVisitNote.drawerItems,
  28: FormDataMedicalSocialServicesMissedVisitNote.drawerItems,
  29: FormDataHomeHealthSideMissedVisitNote.drawerItems,
  30: FormDataSkilledNursingEvaluation.drawerItems,
  31: FormDataPhysicalTherapyEvaluation.ptEvalFormDrawerItems,
  32: FormDataOtEvaluation.drawerItems,
  33: FormDataStEvaluation.drawerItems,

  34: FormDataHomeHealthAideVisitNote.drawerItems,
  35: FormDataCareCoordinationNote.drawerItems,
  36: FormDataSkilledNursingVisitNote.drawerItems,
  37: FormDataPhysicalTherapyVisitNote.drawerItems,
  38: FormDataOccupationalTherapyVisitNote.drawerItems,
  39: FormDataSpeechTherapyVisitNote.drawerItems,
  40: FormDataSpeechTherapyReassessment.drawerItems,
  41: FormDataPhysicalTherapyReassessment.drawerItems,
  42: FormDataOccupationalTherapyReassessment.drawerItems,
  43: FormDataSkilledNursingDischargeVisitNote.drawerItems,
  44: FormDataPhysicalTherapyDischargeVisitNote.drawerItems,
  45: FormDataOccupationalTherapyDischargeVisitNote.drawerItems,
  46: FormDataSpeechTherapyDischargeVisitNote.drawerItems,
  // RECERT
  47: FormDataRnRecert.rnRecertDrawerItems,
  48: FormDataPTRecert.ptRecertDrawerItems,
  49: FormDataOTRecert.otRecertDrawerItems,
  50: FormDataSTRecert.stRecertDrawerItems,
  // OTHER FOLLOW UP
  51: FormDataOtherFollowUp.rnFollowUpDrawerItems,
  52: FormDataPTOtherFollowUp.ptFollowUpDrawerItems,
  53: FormDataOTOtherFollowUp.otFollowUpDrawerItems,
  54: FormDataSTOtherFollowUp.stFollowUpDrawerItems,
  // DISCHARGE
  55: FormDataRnDischarge.rnDischargeDrawerItems,
  56: FormDataPtDischarge.ptDischargeDrawerItems,
  57: FormDataOtDischarge.otDischargeDrawerItems,
  58: FormDataStDischarge.stDischargeDrawerItems,

  59: FormDataNoticeOfMedicareNonCoverage.drawerItems,
  60: FormDataHomeHealthChangeOfCareNotice.drawerItems,
  61: FormDataKaiserNotificationOfMedicareNonCoverage.drawerItems,
  62: FormDataAdvanceBeneficiaryNoticeOfNonCoverage.drawerItems,
  63: FormDataCornellScale.drawerItems,
  64: FormDataOxygenSafetyAssessment.drawerItems,
  65: FormDataMedicalSocialServicesVisitNote.drawerItems,
  66: FormDataInfectionIdentificationReport.drawerItems,
  67: FormDataMedicalSocialServicesDischargeVisitNote.drawerItems,
  68: FormDataPatientIncidentReport.drawerItems,
  69: FormDataEmployeeIncidentReport.drawerItems,
  70: FormDataPhysicianDMERequest.drawerItems,
  71: FormDataMedicalSocialServicesEvaluation.drawerItems,
  72: FormDataCaseConference.drawerItems,
  73: FormDataPhysicianOrder.drawerItems,
  74: FormDataMedicationProfile.drawerItems,
  75: FormDataNutritionalAssessmentAndServicePlan.drawerItems,
  76: FormDataSupervisoryNote.drawerItems,
  77: FormDataSupervisoryNote.ptDrawerItems,
  78: FormDataSupervisoryNote.otDrawerItems,
  79: FormDataSupervisoryNote.stDrawerItems,
};

