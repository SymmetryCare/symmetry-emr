import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/ai_summary_manager.dart';

import 'patients_data_summary_popup.dart';

/// AI Summary of a filled form / note of the patient chart.
Future<void> showFormAiSummary(BuildContext context, {required int patientFormId}) {
  return showDialog(
    context: context,
    builder: (_) => PatientsDataSummaryPopup(
      load: (refresh) => getFormAiSummary(context, patientFormId, refresh: refresh),
    ),
  );
}

/// AI Summary of a document of the patient chart (Patient Data).
Future<void> showDocumentAiSummary(
  BuildContext context, {
  required int patientId,
  required String fileUrl,
  required String name,
}) {
  return showDialog(
    context: context,
    builder: (_) => PatientsDataSummaryPopup(
      load: (refresh) => getDocumentAiSummary(context, patientId: patientId, fileUrl: fileUrl, name: name, refresh: refresh),
    ),
  );
}

/// AI Summary of the patient, in categories, with a link to the chart.
/// [openChart] returns why the chart could not be opened, or null.
Future<void> showPatientAiSummary(
  BuildContext context, {
  required int patientId,
  Future<String?> Function()? openChart,
}) {
  return showDialog(
    context: context,
    builder: (_) => PatientsDataSummaryPopup(
      title: 'Patient AI Summary',
      load: (refresh) => getPatientAiSummary(context, patientId, refresh: refresh),
      onOpenChart: openChart,
    ),
  );
}
