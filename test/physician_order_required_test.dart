import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

void main() {
  FormBuilderProvider physicianOrder() => FormBuilderProvider()
    ..setQuestions(QuestionDataModel.listFromJsonList(
        FormDataPhysicianOrder.physicianOrder['questions'] as List));

  test('an empty Physician Order misses the S-BAR and the Verbal / Non-Verbal choice', () {
    final form = physicianOrder();
    expect(form.notAttempted.map((q) => q.question.id),
        [physicianOrderSbarQuestionId, physicianOrderVerbalQuestionId]);
    expect(form.titleOf(form.notAttempted.last), verbalChoiceTitle);
  });

  test('S-BAR filled in and Non-Verbal picked: nothing blocks Submit', () {
    final form = physicianOrder();
    final sbar = form.getQuestionById(physicianOrderSbarQuestionId)!;
    sbar.subQuestionWrappers.isNotEmpty
        ? sbar.subQuestionWrappers.first.updateTextFieldValue(0, 'Patient is a 64-year-old male.')
        : sbar.updateTextFieldValue(0, 'Patient is a 64-year-old male.');
    expect(form.notAttempted.map((q) => q.question.id), [physicianOrderVerbalQuestionId]);
    form.getQuestionById(physicianOrderVerbalQuestionId)!.subQuestionWrappers.first.setOption(1);
    expect(form.notAttempted, isEmpty);
  });

  test('Order Type and Plan of Care are optional', () {
    for (final id in [731136003, 731136004]) {
      expect(isOptionalQuestion(id), isTrue);
    }
    expect(isOptionalQuestion(physicianOrderSbarQuestionId), isFalse);
    expect(isOptionalQuestion(physicianOrderVerbalQuestionId), isFalse);
  });
}
