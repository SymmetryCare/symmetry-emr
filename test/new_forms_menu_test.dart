import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

void main() {
  test('reads the three columns of forms a discipline may start', () {
    final menu = NewFormsMenu.fromJson({
      'discipline': 'HHA',
      'columns': [
        [
          {'formId': 35, 'label': 'Care Coordination Note'}
        ],
        [
          {'formId': 68, 'label': 'Incident Report'}
        ],
        [
          {'formId': '66', 'label': 'Infection Control Report'}
        ],
      ],
    });
    expect(menu.discipline, 'HHA');
    expect(menu.columns.map((c) => c.map((f) => f.label).toList()).toList(), [
      ['Care Coordination Note'],
      ['Incident Report'],
      ['Infection Control Report'],
    ]);
    expect(menu.columns[2].single.formId, 66);
    expect(menu.isEmpty, isFalse);
  });

  test('drops broken entries and reads a broken answer as empty', () {
    final menu = NewFormsMenu.fromJson({
      'discipline': null,
      'columns': [
        [
          {'formId': 0, 'label': 'x'},
          {'formId': 5, 'label': ' '},
          'junk',
        ],
      ],
    });
    expect(menu.discipline, isNull);
    expect(menu.isEmpty, isTrue);
    expect(NewFormsMenu.fromJson('nope').isEmpty, isTrue);
  });
}
