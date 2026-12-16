import 'package:symmetry_emr/app/resources/color.dart';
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

/// AI summary of the corrections asked for on a form, so the clinician can
/// tell whether it is a quick fix (Need Correction rows).
Future<void> showCorrectionsAiSummary(BuildContext context, {required int patientFormId}) {
  return showDialog(
    context: context,
    builder: (_) => PatientsDataSummaryPopup(
      title: 'Corrections: AI Summary',
      load: (refresh) => getCorrectionsAiSummary(context, patientFormId, refresh: refresh),
    ),
  );
}

/// The AI summary button on a Need Correction row: opens the corrections
/// summary. Shows the blue "i" by default; [logo] shows the AI star logo
/// instead (patient chart Outstanding Documentation).
class CorrectionsAiIcon extends StatelessWidget {
  final int patientFormId;
  final double size;
  final bool logo;
  const CorrectionsAiIcon({
    super.key,
    required this.patientFormId,
    this.size = 16,
    this.logo = false,
  });

  /// The AI star logo, a PNG from logo.svg: flutter_svg cannot draw the
  /// SVG's blur filters, so the SVG would lose its soft gradient.
  static const logoAsset = 'assets/png/ai_summary_logo.png';

  @override
  Widget build(BuildContext context) {
    if (patientFormId <= 0) return const SizedBox.shrink();
    return Tooltip(
      message: 'AI summary of the corrections needed',
      child: InkWell(
        key: ValueKey('corrections-ai-$patientFormId'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => showCorrectionsAiSummary(context, patientFormId: patientFormId),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: logo
              ? Image.asset(logoAsset, width: size, height: size)
              : Icon(Icons.info_outline, size: size, color: ColorManager.blueprime),
        ),
      ),
    );
  }
}
