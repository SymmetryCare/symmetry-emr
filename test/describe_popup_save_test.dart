import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

void main() {
  test('Save in the describe popup leaves Yes selected with the text', () {
    final q = QuestionWrapper(
      question: QuestionDataModel.fromJson({
        'question_type_id': 470744004,
        'type': 'OPTION',
        'question_type': 'NON-COMPREHENSIVE',
        'title': '<b>Any MD/ER visits/hospitalization since last visit?</b>',
        'dynamic_type': true,
        'question_options': [
          {'index': 0, 'label': 'No', 'value': 'No', 'selected': false},
          {'index': 1, 'label': 'Yes', 'value': 'Yes', 'selected': false, 'popup_code': 'TEXTFIELDPOPUP'},
        ],
      }),
    );
    // What DynamicOptionSection does on the popup's Save: the text, then
    // the tap selects the option.
    q.toggleOption(0); // No was picked before
    q.addNotesToOption(1, 'ER visit 12/10');
    q.toggleOption(1);
    final options = q.question.options!;
    expect(options[1].value, 'ER visit 12/10');
    expect(options[1].selected, isTrue);
    expect(options[0].selected, isFalse);
    expect(q.isAnswered, isTrue);
  });
}
