import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_chart_records.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_rules.dart';

void main() {
  test('a sheet is shown only when there is something to read', () {
    String? message(Map<String, dynamic> j) =>
        medicationSheetMessage(MedicationInformation.fromJson(j));
    expect(message({'status': 'available', 'sections': [{'title': 'Uses', 'text': 'Pain.'}]}), isNull);
    expect(message({'status': 'available', 'boxedWarning': 'Bleeding.'}), isNull);
    expect(message({'status': 'available', 'sections': [{'title': 'Uses', 'text': ''}]}), kNoMedicationInfo);
    expect(message({'status': 'not_found'}), kNoMedicationInfo);
    expect(message({'status': 'unavailable'}), kMedicationInfoUnavailable);
    expect(message({}), kMedicationInfoUnavailable);
  });

  test('classification and teaching: the text, N/A, or not available yet', () {
    final known = MedicationInformation.fromJson(
        {'status': 'available', 'classification': 'NSAID', 'teaching': null});
    expect(medicationInfoValue(known, known.classification), 'NSAID');
    expect(medicationInfoValue(known, known.teaching), 'N/A');
    const none = MedicationInformation(status: MedicationInfoStatus.unavailable);
    expect(medicationInfoValue(none, none.teaching), 'Not available yet');
  });

  test('the source line', () {
    MedicationInformation of(Object? source) =>
        MedicationInformation.fromJson({'status': 'available', 'source': source});
    expect(medicationSourceLine(of({'name': 'Drug database', 'updatedAt': '2026-12-05'})),
        'Source: Drug database. Updated 12/05/2026.');
    expect(medicationSourceLine(of({'name': 'Drug database'})), 'Source: Drug database.');
    expect(medicationSourceLine(of(null)), '');
  });

  test("the chart's row keeps what the details popup needs", () {
    final m = parseMedications({
      'data': [
        {'id': 7, 'name': 'Old', 'dose': '5 mg', 'specialInstructions': 'With food',
         'status': 'DISCONTINUED', 'endDate': '2026-01-05T00:00:00.000Z'},
      ],
    }).single.details!;
    expect(m.id, 7);
    expect(m.specialInstructions, 'With food');
    expect(m.status, 'discontinued');
    expect(m.discontinuedDate, startsWith('2026-01-05'));
  });
}
