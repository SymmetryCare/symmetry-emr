import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

/// Hold choices (label shown → API holdType), as POST /patient-medications/:id/hold takes them.
const Map<String, String> kHoldTypes = {
  'Hold Next Dose': 'next_dose',
  'Hold # of Doses': 'number_of_doses',
  'Hold until Date': 'until_date',
};

/// Resume choices (label shown → API resumeType).
const Map<String, String> kResumeTypes = {
  'Resume same regimen': 'same_regimen',
  'Resume with changed regimen': 'changed_regimen',
};

/// What the Hold popup saves.
class HoldRequest {
  const HoldRequest({required this.holdType, required this.resumeType, this.doses, this.untilDate});

  final String holdType;
  final String resumeType;
  final int? doses;

  /// YYYY-MM-DD.
  final String? untilDate;

  Map<String, dynamic> toJson() => {
        'holdType': holdType,
        'resumeType': resumeType,
        if (doses != null) 'doses': doses,
        if (untilDate != null) 'untilDate': untilDate,
      };
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The request for the popup's choices, or the message to show when one is missing.
({HoldRequest? request, String? error}) holdRequestFrom({
  required String? hold,
  required String? resume,
  required String dosesText,
  required DateTime? untilDate,
  required DateTime today,
}) {
  final holdType = kHoldTypes[hold];
  if (holdType == null) return (request: null, error: 'Select how to hold the medication.');
  int? doses;
  String? until;
  if (holdType == 'number_of_doses') {
    doses = int.tryParse(dosesText.trim());
    if (doses == null || doses < 1) return (request: null, error: 'Enter the number of doses to hold (1 or more).');
  }
  if (holdType == 'until_date') {
    if (untilDate == null) return (request: null, error: 'Pick the date to hold until.');
    final day = DateTime(today.year, today.month, today.day);
    if (DateTime(untilDate.year, untilDate.month, untilDate.day).isBefore(day)) {
      return (request: null, error: 'The hold-until date is in the past.');
    }
    until = _iso(untilDate);
  }
  final resumeType = kResumeTypes[resume];
  if (resumeType == null) return (request: null, error: 'Select how to resume the medication.');
  return (
    request: HoldRequest(holdType: holdType, resumeType: resumeType, doses: doses, untilDate: until),
    error: null,
  );
}

/// "Hold 2 doses, then resume same regimen" for a medication on hold ('' otherwise).
String holdSummary(PocMedicationData m) {
  if (m.status != 'on_hold') return '';
  final what = switch (m.holdType) {
    'number_of_doses' when (m.holdDoses ?? 0) > 0 =>
      'Hold ${m.holdDoses} dose${m.holdDoses == 1 ? '' : 's'}',
    'until_date' when m.holdUntilDate.isNotEmpty => 'Hold until ${usFromIsoDate(m.holdUntilDate)}',
    _ => 'Hold next dose',
  };
  final resume = m.holdResumeType == 'changed_regimen'
      ? 'resume with changed regimen'
      : 'resume same regimen';
  return '$what, then $resume';
}
