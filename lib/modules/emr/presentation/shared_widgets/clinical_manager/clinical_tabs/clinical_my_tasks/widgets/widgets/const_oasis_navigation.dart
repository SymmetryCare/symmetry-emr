import 'package:flutter/material.dart';
// removed in extraction: import 'package:universal_html/js.dart';

import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';

Route<T> smoothRoute<T>(Widget page, {Duration? duration}) {
  return PageRouteBuilder<T>(
    transitionDuration: duration ?? const Duration(milliseconds: 400),
    reverseTransitionDuration: duration ?? const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
          .chain(CurveTween(curve: Curves.easeInOutCubic));
      return SlideTransition(
        position: animation.drive(tween),
        child: FadeTransition(opacity: animation, child: child),
      );
    },
  );
}
Future<void> formNavigation({
  required int patientFormId,
  required int ptId,
  required int chartNo,
  required BuildContext context
}) async {
  try {
    final result = await getPatientFormByPatientID(
      context,
      patientFormId: patientFormId,
    );
    String userRole = await TokenManager.getRole();

    if (result == null) {
      return;
    }

    final physicianOrderSubForms = result.subForms
        .where((e) => e.subFormName.contains('Physician Order'))
        .toList();

    Navigator.push(
      context,
      smoothRoute(
        OasisFormMapper(
          form: PatientForm(
            formID: result.formId,
            formName: result.formName,
            fillStatus: result.status,
            subForms: physicianOrderSubForms
                .map((e) => PatientSubForm(
              formID: result.formId,
              subFormID: e.id,
              subFormName: e.subFormName,
              patientFormID: result.patientFormId,
              fillStatus: e.isFilled,
              commentCount: e.comment_count,
            ))
                .toList(),
          ),
          subForm: PatientSubForm(
            formID: result.formId,
            subFormID: physicianOrderSubForms.isNotEmpty
                ? physicianOrderSubForms.first.id
                : 0,
            subFormName: physicianOrderSubForms.isNotEmpty
                ? physicianOrderSubForms.first.subFormName
                : '',
            patientFormID: result.patientFormId,
            commentCount: physicianOrderSubForms.isNotEmpty
                ? physicianOrderSubForms.first.comment_count
                : 0,
            fillStatus: physicianOrderSubForms.isNotEmpty
                ? physicianOrderSubForms.first.isFilled
                : false,
          ),
          patient: ChartPatientReferral(
            patientId: ptId,
            firstName: result.referralData.patientFirstname,
            lastName: result.referralData.patientLastname,
            contactNumber: result.referralData.patientPhone,
            address: result.referralData.patientAddress,
            imageUrl: result.referralData.patientImageUrl,
            gender: Gender(genderID: 1, genderName: 'Male'),
            dateOfBirth: DateTime.now(),
            chartNo: chartNo,
            episodes: [],
          ),
          appBarString: 'Clinical Manager',
          userRole: userRole,
        ),
      ),
    );
  } catch (e, stack) {
    debugPrint('_onTap error: $e\n$stack');
  }
}


Future<void> formPOCNavigation({
  required int patientFormId,
  required int ptId,
  required int chartNo,
  required BuildContext context
}) async {
  try {
    final result = await getPatientFormByPatientID(
      context,
      patientFormId: patientFormId,
    );
    String userRole = await TokenManager.getRole();

    if (result == null) {
      return;
    }

    Navigator.push(
      context,
      smoothRoute(
        OasisFormMapper(
          form: PatientForm(
            formID: result.formId,
            formName: result.formName,
            fillStatus: result.status,
            subForms: result.subForms
                .map((e) => PatientSubForm(
              formID: result.formId,
              subFormID: e.id,
              subFormName: e.subFormName,
              patientFormID: result.patientFormId,
              fillStatus: e.isFilled,
              commentCount: e.comment_count,
            ))
                .toList(),
          ),
          subForm: PatientSubForm(
            formID: result.formId,
            subFormID: result.subForms.isNotEmpty ? result.subForms.first.id : 0,
            subFormName: result.subForms.isNotEmpty ? result.subForms.first.subFormName : '',
            patientFormID: result.patientFormId,
            commentCount: result.subForms.isNotEmpty ? result.subForms.first.comment_count : 0,
            fillStatus: result.subForms.isNotEmpty ? result.subForms.first.isFilled : false,
          ),
          patient: ChartPatientReferral(
            patientId: ptId,
            firstName: result.referralData.patientFirstname,
            lastName: result.referralData.patientLastname,
            contactNumber: result.referralData.patientPhone,
            address: result.referralData.patientAddress,
            imageUrl: result.referralData.patientImageUrl,
            gender: Gender(genderID: 1, genderName: 'Male'),
            dateOfBirth: DateTime.now(),
            chartNo: chartNo,
            episodes: [],
          ),
          appBarString: 'Clinical Manager',
          userRole: userRole,
        ),
      ),
    );
  } catch (e, stack) {
    debugPrint('_onTap error: $e\n$stack');
  }
}