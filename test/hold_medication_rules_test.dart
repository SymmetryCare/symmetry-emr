import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/hold_medication_rules.dart';

void main() {
  final today = DateTime(2026, 12, 18);
  ({HoldRequest? request, String? error}) from(String? hold,
          {String? resume = 'Resume same regimen', String doses = '', DateTime? until}) =>
      holdRequestFrom(hold: hold, resume: resume, dosesText: doses, untilDate: until, today: today);

  test('builds the hold request the API takes', () {
    expect(from('Hold Next Dose').request!.toJson(),
        {'holdType': 'next_dose', 'resumeType': 'same_regimen'});
    expect(from('Hold # of Doses', doses: ' 3 ', resume: 'Resume with changed regimen').request!.toJson(),
        {'holdType': 'number_of_doses', 'resumeType': 'changed_regimen', 'doses': 3});
    expect(from('Hold until Date', until: DateTime(2026, 12, 25)).request!.toJson(),
        {'holdType': 'until_date', 'resumeType': 'same_regimen', 'untilDate': '2026-12-25'});
    expect(from('Hold until Date', until: today).request, isNotNull);
  });

  test('says what is missing', () {
    expect(from(null).error, contains('how to hold'));
    expect(from('Hold # of Doses', doses: '0').error, contains('number of doses'));
    expect(from('Hold until Date').error, contains('Pick the date'));
    expect(from('Hold until Date', until: DateTime(2026, 12, 17)).error, contains('past'));
    expect(from('Hold Next Dose', resume: null).error, contains('how to resume'));
  });

  test('reads the hold back from the API and summarises it', () {
    PocMedicationData med(Map<String, dynamic> hold, {String status = 'on_hold'}) =>
        PocMedicationData.fromJson({'id': 1, 'name': 'Warfarin', 'status': status, 'hold': hold});
    final doses = med({'holdType': 'number_of_doses', 'doses': 2, 'untilDate': null, 'resumeType': 'same_regimen'});
    expect(doses.holdDoses, 2);
    expect(holdSummary(doses), 'Hold 2 doses, then resume same regimen');
    expect(holdSummary(med({'holdType': 'until_date', 'untilDate': '2026-12-25', 'resumeType': 'changed_regimen'})),
        'Hold until 12/25/2026, then resume with changed regimen');
    expect(holdSummary(med({'holdType': 'next_dose', 'resumeType': 'same_regimen'})),
        'Hold next dose, then resume same regimen');
    expect(holdSummary(med({}, status: 'active')), '');
  });
}
