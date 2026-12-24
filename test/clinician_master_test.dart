import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/supervision_rules.dart';

VisitClinicianData _staff(int id, String abbr) => VisitClinicianData(
      employeeId: id,
      name: 'Person $id',
      imageUrl: '',
      phone: '',
      employeeTypeId: id,
      employeeTypeAbbreviation: abbr,
      employeeTypeColor: '#000000',
    );

/// What GET /employee-types/clinician-master returns for a row.
Map<String, dynamic> _row(String code, String parent,
        {bool supervised = false,
        List<String> supervisors = const [],
        List<String> supervises = const [],
        int? days}) =>
    {
      'id': 1,
      'employeeTypeId': 99,
      'code': code,
      'parentDiscipline': parent,
      'requiresSupervisor': supervised,
      'supervisorCodes': supervisors,
      'canSuperviseCodes': supervises,
      'oasisEligible': false,
      'evaluationPermitted': false,
      'supervisionIntervalDays': days,
      'name': 'x',
    };

void main() {
  final defaults = ClinicianMaster.defaults;

  test('assistants and whom they work under (defaults)', () {
    expect(['LVN', 'lpn', 'PTA', 'COTA', 'OTA'].map(defaults.isAssistant), everyElement(isTrue));
    expect(['RN', 'PT', 'OT', 'ST', 'MSW', 'RD', 'HHA', 'QA', ''].map(defaults.isAssistant),
        everyElement(isFalse));
    expect(['LVN', 'PTA', 'COTA', 'HHA', 'QA'].map(defaults.leadOf), ['RN', 'PT', 'OT', 'HHA', 'QA']);
    expect(['RN', 'PT', 'OT', 'ST'].map(defaults.assistantsOf), [
      ['LVN'],
      ['PTA'],
      ['COTA'],
      <String>[],
    ]);
  });

  test('the Plan of Care staff are as they were before the master', () {
    expect(planOfCareStaffOf(defaults), {
      'SN': ['SN', 'RN', 'LVN', 'LPN'],
      'PT': ['PT', 'PTA'],
      'OT': ['OT', 'COTA', 'OTA'],
      'ST': ['ST', 'SLP'],
      'MSW': ['MSW'],
      'HHA': ['HHA'],
      'RD': ['RD', 'RDN'],
    });
    expect({for (final d in kPlanOfCareDisciplines) d: frequencySupervisor(d, defaults)},
        {'SN': 'RN', 'PT': 'PT', 'OT': 'OT', 'ST': null, 'MSW': null, 'HHA': null, 'RD': null});
  });

  test('a server row wins over the default; the first of two', () {
    final m = ClinicianMaster([
      ClinicianTypeRules.fromJson(_row('hha', 'hha', supervised: true, supervisors: ['RN'], days: 21)),
      ClinicianTypeRules.fromJson(_row('HHA', 'HHA', supervised: true, days: 7)),
    ]);
    expect(m.rulesOf('HHA')!.supervisionIntervalDays, 21);
    expect(m.rulesOf('HHA')!.supervisorCodes, ['RN']);
    expect(supervisionIntervalFor(_staff(1, 'HHA'), m), 21);
    expect(supervisionIntervalDays([_staff(1, 'HHA'), _staff(2, 'LVN')], m), 21);
    expect(m.rulesOf('PTA')!.supervisorCodes, ['PT']);
  });

  test('a speech assistant the agency adds is treated as one everywhere', () {
    final m = ClinicianMaster([
      ClinicianTypeRules.fromJson(_row('ST', 'ST', supervises: ['HHA', 'SLPA'])),
      ClinicianTypeRules.fromJson(
          _row('SLPA', 'ST', supervised: true, supervisors: ['ST'], days: 30)),
    ]);
    expect(m.isAssistant('SLPA'), isTrue);
    expect(m.leadOf('SLPA'), 'ST');
    expect(planOfCareStaffOf(m)['ST'], ['ST', 'SLP', 'SLPA']);
    expect(frequencySupervisor('ST', m), 'ST');
    expect(followRequestFor('ST', 'ST', m), 'SLPA');
    expect(followRequestFor('ST', 'ST', defaults), isNull);
    expect(supervisesStaff('ST', _staff(1, 'SLPA'), m), isTrue);
    expect(supervisesStaff('ST', _staff(1, 'SLPA'), defaults), isFalse);
    expect(supervisoryFormForClinician(_staff(1, 'SLPA'), 79, m), 79);
    expect(recertDisciplineGroup('SLPA', m), isNull); // ST row from the server: oasisEligible false
  });

  test('the defaults still give the rules they had', () {
    expect(followRequestFor('SN', 'PT', defaults), 'LVN');
    expect(followRequestFor('PT', 'PT', defaults), 'PTA');
    expect(followRequestFor('PT', 'RN', defaults), isNull);
    expect(followRequestFor('OT', 'OT', defaults), 'COTA');
    expect(plotRule('PTA', 'PT', master: defaults), PlotRule.none);
    expect(plotRule('ST', 'HHA', master: defaults), PlotRule.frequency);
    expect(['LVN', 'PTA', 'COTA', 'HHA', 'RN'].map((a) => supervisoryFormForClinician(_staff(1, a), 76, defaults)),
        [76, 77, 78, 80, 76]);
    expect(['SN', 'LVN', 'PTA', 'OTA', 'SLP', 'HHA', 'RD'].map((d) => recertDisciplineGroup(d, defaults)),
        ['RN', 'RN', 'PT', 'OT', 'ST', null, null]);
  });
}
