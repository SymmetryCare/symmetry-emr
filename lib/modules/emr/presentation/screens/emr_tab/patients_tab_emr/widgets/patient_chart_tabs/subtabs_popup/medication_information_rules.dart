// What the medication information sheet and the details popup say when there is
// nothing to read (no widgets, no API), so it can be tested on the VM.
// Backend: GET /patient-medications/:id/information.
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';

const String kNoMedicationInfo = 'There is no information for this medication.';
const String kMedicationInfoUnavailable = 'Medication information is not available yet.';

/// Said instead of the sheet; null when there is a sheet to show.
String? medicationSheetMessage(MedicationInformation info) => switch (info.status) {
      MedicationInfoStatus.unavailable => kMedicationInfoUnavailable,
      MedicationInfoStatus.notFound => kNoMedicationInfo,
      MedicationInfoStatus.available => info.hasSheet ? null : kNoMedicationInfo,
    };

/// The details popup's Classification or Teaching: its [text], or why there is
/// none. "N/A" only when the database was asked and has none.
String medicationInfoValue(MedicationInformation info, String text) =>
    info.status == MedicationInfoStatus.unavailable
        ? 'Not available yet'
        : orEmpty(text);

/// "Source: Name. Updated 12/05/2026." ('' when the source was not sent).
String medicationSourceLine(MedicationInformation info) {
  if (info.sourceName.trim().isEmpty) return '';
  final updated = info.sourceUpdatedAt.trim();
  return 'Source: ${info.sourceName.trim()}.'
      '${updated.isEmpty ? '' : ' Updated ${usDateFromString(updated)}.'}';
}
