import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/text_popup_title.dart';

void main() {
  test('the visit note history questions ask their own question', () {
    expect(textPopupTitle('<b>Any medication changes since last visit?</b>', 'Yes'),
        'Please describe the medication changes');
    expect(textPopupTitle('<b>Any MD/ER visits/hospitalizations since last visit?</b>', 'Yes'),
        'Please describe the MD/ER visits or hospitalizations');
    expect(
        textPopupTitle('<b>Signs or symptoms or new diagnosis of infection since last visit?</b>', 'Yes'),
        'Please describe the signs, symptoms or new diagnosis of infection');
  });

  test('the same questions as other forms word them', () {
    expect(textPopupTitle('<b>Any MD/ER visits/hospitalization since last visit?</b>', 'Yes'),
        'Please describe the MD/ER visits or hospitalizations');
    expect(textPopupTitle('<b>Sign or symptoms or new diagnosis of infection since last visit?</b>', 'Yes'),
        'Please describe the signs, symptoms or new diagnosis of infection');
  });

  test('any other question is never blank', () {
    expect(textPopupTitle('Honors patient&nbsp;rights?', 'No (specify details)'),
        'Honors patient rights?<br>No (specify details): please specify details');
    expect(textPopupTitle(null, 'Other'), 'Other: please specify details');
    expect(textPopupTitle('', ''), 'Please specify details');
  });
}
