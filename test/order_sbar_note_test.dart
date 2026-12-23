import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

// Edit Medications from a Physician Order (5.2.7): the medications saved in
// the popup are written in that order, and its S-BAR shows the new list.
void main() {
  const brief = 'Patient is a 64-year-old male referred to home health for Neuropathy.';
  const oldPart = '$kMedicationNoteHeading\n'
      'New: Lisinopril, 10 mg, daily.\n'
      'No drug interactions noted.';
  const newPart = '$kMedicationNoteHeading\n'
      'New: Lisinopril, 10 mg, daily.\n'
      'New: Ibuprofen, 400 mg.\n'
      'Drug interactions noted:\n'
      '- Lisinopril 10 mg + Ibuprofen 400 mg: Kidney injury (Drug Interaction).';

  group('withMedicationNote', () {
    test('replaces the medication part, keeping the brief and what was typed after', () {
      const sbar = '$brief\n\n$oldPart\n\nPlease call with questions.';
      expect(withMedicationNote(sbar, newPart),
          '$brief\n\n$newPart\n\nPlease call with questions.');
    });

    test('replaces a part that had interactions, all of its "- " lines', () {
      const sbar = '$brief\n\n$newPart';
      expect(withMedicationNote(sbar, oldPart), '$brief\n\n$oldPart');
    });

    test('adds the part at the end when the S-BAR has none', () {
      expect(withMedicationNote(brief, oldPart), '$brief\n\n$oldPart');
      expect(withMedicationNote('', oldPart), oldPart);
    });

    test('an older part without interactions is replaced up to its blank line', () {
      const sbar = '$brief\n\n$kMedicationNoteHeading\nNew: Lisinopril, 10 mg.\n\nTyped note.';
      expect(withMedicationNote(sbar, oldPart), '$brief\n\n$oldPart\n\nTyped note.');
    });

    test('an empty note leaves the S-BAR as it is', () {
      expect(withMedicationNote('$brief\n\n$oldPart', '  '), '$brief\n\n$oldPart');
    });
  });

  test('the order on screen shows the new note in its S-BAR box', () {
    final provider = FormBuilderProvider();
    provider.setQuestions([
      QuestionDataModel.fromJson({
        'question_type_id': physicianOrderSbarQuestionId,
        'type': 'TEXTFIELD',
        'question_type': 'QUESTIONTYPEBOTH',
        'title': '<b>Situation, Background, Assessment, Recommendation:</b>',
        'question_options': [
          {'index': 0, 'label': '', 'value': '$brief\n\n$oldPart', 'selected': true},
        ],
      }),
    ]);
    final option = provider.getQuestionById(physicianOrderSbarQuestionId)!.question.options![0];
    final controller = TextEditingController(text: option.value);
    option.textEditingController = controller;

    expect(applyOrderMedicationNote(provider, newPart), isTrue);

    final now = provider.getQuestionById(physicianOrderSbarQuestionId)!.question.options![0];
    expect(now.value, '$brief\n\n$newPart');
    expect(now.selected, isTrue);
    expect(identical(now.textEditingController, controller), isTrue);
    expect(controller.text, '$brief\n\n$newPart');
  });

  test('a form without an S-BAR is left alone', () {
    expect(applyOrderMedicationNote(FormBuilderProvider(), newPart), isFalse);
  });

  // Edit Allergies → Create Order (6.2): the allergy part sits next to the
  // medication part, each replaced on its own.
  group('allergy part', () {
    const one = '$kNewAllergyPrefix Penicillin, reaction Rash.\nNo drug interactions noted.';
    const two = '$kAllergyNoteHeading\nNew: Penicillin, reaction Rash.\nRemoved: Latex.\n'
        'Drug interactions noted:\n- Penicillin + Amoxicillin: conflicts (Allergy).';

    test('is added after the medication part, then replaced in place', () {
      final withOne = withNotePart('$brief\n\n$newPart', one, OrderNotePart.allergy);
      expect(withOne, '$brief\n\n$newPart\n\n$one');
      expect(withNotePart(withOne, two, OrderNotePart.allergy), '$brief\n\n$newPart\n\n$two');
    });

    test('the medication part is replaced without touching it', () {
      final sbar = '$brief\n\n$oldPart\n\n$two';
      expect(withNotePart(sbar, newPart, OrderNotePart.medication), '$brief\n\n$newPart\n\n$two');
    });
  });

  // Recert/DC Decisions → "Physician Order" (client call 22 Dec 2026): the
  // new order opens with a request for a visit in the recert window.
  group('recert visit request', () {
    const recert = '$kRecertVisitNoteHeading\n'
        'Charles Bennett is due for recertification.\n'
        'Requesting 1 additional RN visit in the recert window.';

    FormBuilderProvider orderOnScreen(String sbar) {
      final provider = FormBuilderProvider();
      provider.setQuestions([
        QuestionDataModel.fromJson({
          'question_type_id': physicianOrderSbarQuestionId,
          'type': 'TEXTFIELD',
          'question_type': 'QUESTIONTYPEBOTH',
          'title': '<b>Situation, Background, Assessment, Recommendation:</b>',
          'question_options': [
            {'index': 0, 'label': '', 'value': sbar, 'selected': sbar.isNotEmpty},
          ],
        }),
      ]);
      return provider;
    }

    String sbarOf(FormBuilderProvider p) =>
        p.getQuestionById(physicianOrderSbarQuestionId)!.question.options![0].value;

    test('is added after the brief, and replaced in place, not twice', () {
      final once = withNotePart(brief, recert, OrderNotePart.recert);
      expect(once, '$brief\n\n$recert');
      expect(withNotePart(once, recert, OrderNotePart.recert), once);
    });

    test('a queued note is written when that order opens, once, as unsaved', () {
      queueOrderNote(501, recert, OrderNotePart.recert);
      final other = orderOnScreen(brief);
      expect(applyQueuedOrderNote(other, 502), isFalse, reason: 'another order');
      expect(sbarOf(other), brief);

      final order = orderOnScreen(brief);
      expect(applyQueuedOrderNote(order, 501), isTrue);
      expect(sbarOf(order), '$brief\n\n$recert');
      expect(order.hasUnsavedChanges, isTrue);
      expect(applyQueuedOrderNote(orderOnScreen(brief), 501), isFalse,
          reason: 'used up');
    });

    test('waits for the section that has the S-BAR', () {
      queueOrderNote(503, recert, OrderNotePart.recert);
      expect(applyQueuedOrderNote(FormBuilderProvider(), 503), isFalse);
      final order = orderOnScreen('');
      expect(applyQueuedOrderNote(order, 503), isTrue);
      expect(sbarOf(order), recert);
    });
  });
}
