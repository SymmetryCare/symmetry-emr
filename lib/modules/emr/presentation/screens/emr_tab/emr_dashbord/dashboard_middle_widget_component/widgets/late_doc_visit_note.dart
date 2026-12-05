import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';

import 'dashboard_summary_model.dart';

/// The visit-note forms the OASIS form builder has built in (formMapper ids).
const _skilledNursingNote = (36, 'Skilled Nursing Visit Note');
const _physicalTherapyNote = (37, 'Physical Therapy Visit Note');
const _occupationalTherapyNote = (38, 'Occupational Therapy Visit Note');
const _speechTherapyNote = (39, 'Speech Therapy Visit Note');
const _homeHealthAideNote = (34, 'Home Health Aide Visit Note');
const _socialServicesNote = (65, 'Medical Social Services Visit Note');

/// Picks the visit note for a row from its visit type text. Skilled Nursing
/// when nothing matches.
(int, String) visitNoteFormFor(String visitType) {
  final text = ' ${visitType.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), ' ')} ';
  bool has(List<String> words) => words.any(text.contains);
  if (has(['physical therapy', ' pt ', ' pta '])) return _physicalTherapyNote;
  if (has(['occupational', ' ot ', ' cota '])) return _occupationalTherapyNote;
  if (has(['speech', ' st ', ' slp '])) return _speechTherapyNote;
  if (has(['aide', ' hha '])) return _homeHealthAideNote;
  if (has(['social', ' msw ', ' mss '])) return _socialServicesNote;
  return _skilledNursingNote;
}

/// Late and Pending Documentation row tap: opens the visit's note in the OASIS form
/// screen so the clinician can finish their documentation.
///
/// TODO(backend): `GET /patient-visits/clinician/dashboard-summary` does not
/// send the note's `patientFormId` / `formId` for `lateDocumentation` and
/// `pendingDocumentation` items yet. Until it does, this opens the note's built-in questions
/// (patientFormID -1), so nothing is loaded from or saved to the server.
/// When the backend sends them, load the saved note the way
/// NeedCorrectionPopup._onTap does (getPatientFormByPatientID →
/// PatientForm.fromDetails) and drop the static form below.
Future<void> openLateDocumentationNote(
  BuildContext context, {
  required SummaryVisit visit,
  AssignedPatientData? patient,
}) async {
  final (formId, formName) = visitNoteFormFor(visit.visitType);
  final sections = <PatientSubForm>[
    for (final entry in (formMapper[formId] ?? const {}).entries)
      PatientSubForm(
        formID: formId,
        subFormID: entry.key as int,
        subFormName: '${(entry.value as Map)['title'] ?? 'Section'}',
        patientFormID: -1,
        fillStatus: false,
        commentCount: 0,
      ),
  ];
  if (sections.isEmpty) return;

  final name = (visit.patientName.isNotEmpty
          ? visit.patientName
          : patient?.patientName ?? '')
      .trim();
  final space = name.indexOf(' ');
  final role = await TokenManager.getRole();
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => OasisFormMapper(
      appBarString: 'Dashboard',
      userRole: role,
      form: PatientForm(
        formID: formId,
        formName: formName,
        fillStatus: '',
        subForms: sections,
      ),
      subForm: sections.first,
      patient: ChartPatientReferral(
        patientId: visit.patientId,
        firstName: space < 0 ? name : name.substring(0, space),
        lastName: space < 0 ? '' : name.substring(space + 1),
        contactNumber: '',
        address: '',
        imageUrl: visit.imgUrl.startsWith('http')
            ? visit.imgUrl
            : patient?.imgUrl ?? '',
        gender: null,
        dateOfBirth: ClinicTime.parse(patient?.dob) ?? DateTime.now(),
        chartNo: patient?.mrn ?? int.tryParse(visit.mrn) ?? 0,
        episodes: [],
      ),
    ),
  ));
}
