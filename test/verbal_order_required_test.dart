import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/form_data_start_of_care.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

/// Task 3.2: a verbal order counts as signed, so all its fields are needed.
void main() {
  QuestionWrapper section(Map<String, dynamic> form, int questionTypeId) {
    final q = (form['questions'] as List)
        .cast<Map>()
        .firstWhere((q) => q['question_type_id'] == questionTypeId);
    return QuestionWrapper(question: QuestionDataModel.fromJson(Map<String, dynamic>.from(q)));
  }

  SubQuestionWrapper row(QuestionWrapper q, String startsWith) => q.subQuestionWrappers.firstWhere(
      (r) => r.subQuestion.title.replaceAll(RegExp(r'<[^>]*>'), '').toLowerCase().startsWith(startsWith.toLowerCase()));

  group('Physician Order', () {
    QuestionWrapper order() => section(
        FormDataPhysicianOrder.physicianOrder, physicianOrderVerbalQuestionId);

    test('nothing picked by default: Submit requires an explicit choice', () {
      final q = order();
      expect(q.subQuestionWrappers.first.subQuestion.options
          .where((option) => option.selected), isEmpty);
      expect(verbalOrderMissing([q]), [verbalChoiceTitle]);
    });

    test('Verbal Order picked: received by, from, date and time are needed', () {
      final q = order();
      q.subQuestionWrappers.first.setOption(0); // Verbal Order
      expect(verbalOrderMissing([q]), [
        'Verbal Order: Verbal Order received by',
        'Verbal Order: Verbal Order received from',
        'Verbal Order: Date order received',
        'Verbal Order: Time order received',
      ]);
      row(q, 'Verbal Order received by').updateTextFieldValue(0, 'Nurse Ann');
      row(q, 'Verbal Order received from').updateTextFieldValue(0, 'Dr. Lee');
      row(q, 'Date order received').updateTextFieldValue(0, '01/04/2027');
      expect(verbalOrderMissing([q]), ['Verbal Order: Time order received']);
      row(q, 'Time order received').updateTextFieldValue(0, '09:30 AM');
      expect(verbalOrderMissing([q]), isEmpty);
    });

    test('Non-Verbal Order picked: nothing needed, even with a name typed', () {
      final q = order();
      q.subQuestionWrappers.first.setOption(1);
      row(q, 'Verbal Order received from').updateTextFieldValue(0, 'Dr. Lee');
      expect(verbalOrderMissing([q]), isEmpty);
    });

    test('nothing picked but who gave it typed (an old order): the choice is still needed', () {
      final q = order();
      row(q, 'Verbal Order received from').updateTextFieldValue(0, 'Dr. Lee');
      expect(verbalOrderMissing([q]), [verbalChoiceTitle]);
    });
  });

  group('Start of Care', () {
    QuestionWrapper soc() => section(FormDataStartOfCare.carePlanningCoordination, 0010033004);

    test('untouched, or Not Received ticked: nothing needed', () {
      expect(verbalOrderMissing([soc()]), isEmpty);
      final q = soc();
      q.subQuestionWrappers.first.toggleOption(0); // Not Received
      row(q, 'Date Obtained').updateTextFieldValue(0, '01/04/2027');
      expect(verbalOrderMissing([q]), isEmpty);
    });

    test('started: who gave it, date and time are needed', () {
      final q = soc();
      row(q, 'Date Obtained').updateTextFieldValue(0, '01/04/2027');
      expect(verbalOrderMissing([q]), [
        'Verbal Order: Verbal Order for plan of care received from',
        'Verbal Order: Time Obtained',
      ]);
    });
  });

  test('the verbal order fields show only once Verbal Order is picked', () {
    final q = section(FormDataPhysicianOrder.physicianOrder, physicianOrderVerbalQuestionId);
    final radio = q.subQuestionWrappers.first;
    expect(verbalOrderPicked(radio), isFalse, reason: 'nothing picked');
    radio.setOption(1); // Non-Verbal Order
    expect(verbalOrderPicked(radio), isFalse);
    radio.setOption(0); // Verbal Order
    expect(verbalOrderPicked(radio), isTrue);
  });
}
