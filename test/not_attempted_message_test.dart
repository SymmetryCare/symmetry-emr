import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/not_attempted_message.dart';

void main() {
  test('titles lose their HTML', () {
    expect(cleanQuestionTitle('<b>Topic:</b>&nbsp;'), 'Topic:');
    expect(cleanQuestionTitle(''), 'Untitled question');
  });

  test('message counts the questions', () {
    expect(notAttemptedMessage(1), contains('this question'));
    expect(notAttemptedMessage(5), contains('these 5 questions'));
  });

  testWidgets('a long list is shown in full, not as "Something went wrong"', (tester) async {
    const titles = [
      'Present on this visit?',
      'Patient/caregiver satisfied with care?',
      'Establishes good interpersonal relationships with patient/family?',
      'Demonstrating competency with assigned tasks?',
      'Following care plan?',
      'Following infection control policies procedures?',
      'Reports changes in patient’s condition to supervisor?',
      'Honors patient\'s rights?',
      'Name:',
    ];
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showNotAttemptedPopup(context, titles),
          child: const Text('go'),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Answer all questions'), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);
    expect(find.text('Name:'), findsOneWidget);
    expect(find.text('Present on this visit?'), findsOneWidget);

    // Stays open until OK (no 5 s auto-close).
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Answer all questions'), findsOneWidget);
  });
}
