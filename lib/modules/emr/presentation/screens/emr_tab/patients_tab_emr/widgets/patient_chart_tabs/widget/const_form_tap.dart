import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/data/patient_form_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';

/// Opens a chart form (the blue form name in every patient-chart notes tab:
/// OT, PT, Speech, Skilled Nursing, HHA, …) in the OASIS form screen.
///
/// Shows a loading spinner while the form is fetched and an error popup if
/// it can't be opened, instead of silently doing nothing. [onTap] completes
/// when the form is closed again.
class PatienFormTapping with ChangeNotifier{
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> onTap({
    required BuildContext context,
    required int patientFormId,
    required int ptId,
    required int chartNo}) async {
    // Ignore double-clicks while a form is already loading.
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    final navigator = Navigator.of(context);
    _showLoader(context);

    PatientByPtIdFormModel? result;
    String role = '';
    int myEmployeeId = 0;
    Object? error;
    try {
      // getPatientFormByPatientID returns null on a failed request, which
      // throws here because its return type is non-nullable — caught below.
      result = await getPatientFormByPatientID(
        context,
        patientFormId: patientFormId,
      );
      role = await TokenManager.getRole();
      myEmployeeId = await TokenManager.getEmployeeId();
    } catch (e) {
      error = e;
    }

    _isLoading = false;
    notifyListeners();
    if (navigator.mounted) navigator.pop(); // close the loader
    if (!context.mounted) return;

    if (result == null || error != null) {
      debugPrint('PatienFormTapping: could not load patient form '
          '$patientFormId — $error');
      _showError(context,
          'We couldn\'t load this form. Please check your connection and try again.');
      return;
    }
    if (result.subForms.isEmpty) {
      debugPrint('PatienFormTapping: patient form $patientFormId '
          '(form ${result.formId}) came back with no sections');
      _showError(context, 'This form has no sections to show yet.');
      return;
    }

    final form = result;
    // Editable only by the clinician who created it, while it is still Pending.
    final readOnly = viewOnlyReason(
      status: form.status,
      ownerEmployeeId: form.assignedTo.clinician.staffId,
      myEmployeeId: myEmployeeId,
      ownerName: form.assignedTo.clinician.name,
    );
    // Waits until the form is closed, so a list can reload what changed.
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => OasisFormMapper(
          appBarString: 'Patient-Chart',
          form: PatientForm(
            formID: form.formId,
            formName: form.formName,
            fillStatus: form.status,
            subForms: form.subForms
                .map((e) => PatientSubForm(
              formID: form.formId,
              subFormID: e.id,
              subFormName: e.subFormName,
              patientFormID: form.patientFormId,
              fillStatus: e.isFilled,
              commentCount: e.comment_count
            ))
                .toList(),
          ),
          subForm: PatientSubForm(
            formID: form.formId,
            subFormID: form.subForms.first.id,
            subFormName: form.subForms.first.subFormName,
            patientFormID: form.patientFormId,
            fillStatus: form.subForms.first.isFilled,
            commentCount: form.subForms.first.comment_count,
          ),
          patient: ChartPatientReferral(
            patientId: ptId,
            firstName:form.referralData.patientFirstname,
            lastName: form.referralData.patientLastname,
            contactNumber: form.referralData.patientPhone,
            address: form.referralData.patientAddress,
            imageUrl: form.referralData.patientImageUrl,
            gender: Gender(genderID: 1, genderName: 'Male'),
            dateOfBirth: DateTime.tryParse(form.referralData.patientDob ?? '') ?? DateTime.now(),
            chartNo: form.referralData.patientChartNo,
            episodes: [],
          ),
          userRole: role,
          viewOnlyReason: readOnly,
        ),
      ),
    );
  }

  void _showLoader(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            decoration: BoxDecoration(
              color: ColorManager.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: ColorManager.blueprime),
                const SizedBox(height: 14),
                const Material(
                  color: Colors.transparent,
                  child: Text('Opening form…',
                      style: TextStyle(fontSize: 13, color: Colors.black87)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => StatusPopup.error(message, title: "Couldn't open form"),
    );
  }
}
