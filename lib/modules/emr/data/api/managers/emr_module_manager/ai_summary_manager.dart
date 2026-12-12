import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/ai_summary/ai_summary_data.dart';

AiSummaryData _parse(dynamic data) {
  if (data is Map) return AiSummaryData.fromJson(data.cast<String, dynamic>());
  throw StateError('Unexpected AI summary response');
}

/// The patient in categories (New Visit Request "i"). Throws when the call fails.
Future<AiSummaryData> getPatientAiSummary(BuildContext context, int patientId, {bool refresh = false}) async {
  final r = await Api(context).get(path: '/ai-summary/patient/$patientId${refresh ? '?refresh=true' : ''}');
  return _parse(r.data);
}

/// A filled form / note of the patient chart. Throws when the call fails.
Future<AiSummaryData> getFormAiSummary(BuildContext context, int patientFormId, {bool refresh = false}) async {
  final r = await Api(context).get(path: '/ai-summary/form/$patientFormId${refresh ? '?refresh=true' : ''}');
  return _parse(r.data);
}

/// The corrections a reviewer asked for on a form, and whether it is a
/// quick fix (Need Correction). Throws when the call fails.
Future<AiSummaryData> getCorrectionsAiSummary(BuildContext context, int patientFormId, {bool refresh = false}) async {
  final r = await Api(context).get(path: '/ai-summary/corrections/$patientFormId${refresh ? '?refresh=true' : ''}');
  return _parse(r.data);
}

/// A document of the patient chart (Patient Data). Throws when the call fails.
Future<AiSummaryData> getDocumentAiSummary(
  BuildContext context, {
  required int patientId,
  required String fileUrl,
  String? name,
  bool refresh = false,
}) async {
  final r = await Api(context).post(path: '/ai-summary/document', data: {
    'ptId': patientId,
    'fileUrl': fileUrl,
    if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    if (refresh) 'refresh': true,
  });
  return _parse(r.data);
}
