import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';

/// Opens a visit's note (Patient_Form) in the form builder, as Needs
/// Correction does: loads it, takes its sections from the chart when it has
/// none saved, then pushes the form. Shows a spinner while loading and a
/// popup when it can't be opened.
///
/// [visitId] / [visitType] are only logged ([OPEN-VISIT-FORM] line), to
/// spot a visit linked to the wrong form by the backend.
Future<void> openVisitForm(
  BuildContext context, {
  required int? patientFormId,
  required int patientId,
  int? visitId,
  String? visitType,
}) async {
  Future<void> fail(String message) => showDialog<void>(
        context: context,
        builder: (_) => EMRFailedPopup(title: 'Could not open form', message: message),
      );

  final id = patientFormId ?? 0;
  if (id <= 0) {
    await fail('No note has been started for this visit yet.');
    return;
  }

  final navigator = Navigator.of(context);
  var spinnerUp = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  ).whenComplete(() => spinnerUp = false);
  void hideSpinner() {
    if (spinnerUp) navigator.pop();
    spinnerUp = false;
  }

  try {
    final result = await getPatientFormByPatientID(context, patientFormId: id)
        .timeout(const Duration(seconds: 30));
    if (!context.mounted) return;
    if (result.formId <= 0 || (result.patientFormId > 0 && result.patientFormId != id)) {
      throw StateError('Unexpected patient form details');
    }
    debugPrint('[OPEN-VISIT-FORM] patientId=$patientId visitId=${visitId ?? '-'} '
        'visitType="${visitType ?? '-'}" patientFormId=$id -> '
        'formId=${result.formId} formName="${result.formName}" '
        'chart=${result.chartId} episode=${result.episodeId}');
    final form = PatientForm.fromDetails(result, patientFormId: id);
    final ptId = result.patientId > 0 ? result.patientId : patientId;
    if (form.subForms.isEmpty && ptId > 0 && result.chartId > 0 && result.episodeId > 0) {
      final chart = await FormBuilderManager()
          .getInitFormData(context, patientID: ptId, chartID: result.chartId, episodeID: result.episodeId)
          .timeout(const Duration(seconds: 30));
      if (!context.mounted) return;
      form.subForms = form.sectionsFromChart([
        if (chart['filled'] case final List<PatientForm> filled) ...filled,
        if (chart['unfilled'] case final List<PatientForm> unfilled) ...unfilled,
      ], patientFormId: id);
    }
    hideSpinner();
    if (form.subForms.isEmpty) {
      await fail('This form has no sections to show.');
      return;
    }
    final role = await TokenManager.getRole();
    if (!context.mounted) return;
    final referral = result.referralData;
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => OasisFormMapper(
          form: form,
          subForm: form.subForms.first,
          patient: ChartPatientReferral(
            patientId: ptId,
            firstName: referral.patientFirstname,
            lastName: referral.patientLastname,
            contactNumber: referral.patientPhone,
            address: referral.patientAddress,
            imageUrl: referral.patientImageUrl,
            gender: Gender(genderID: 1, genderName: 'Male'),
            dateOfBirth: DateTime.tryParse(referral.patientDob) ?? DateTime.now(),
            chartNo: referral.patientChartNo,
            episodes: [],
          ),
          userRole: role,
          appBarString: 'EMR - Clinical',
        ),
      ),
    );
  } catch (_) {
    hideSpinner();
    if (context.mounted) await fail('Could not load the selected form. Please try again.');
  } finally {
    hideSpinner();
  }
}
