import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/discipline_follow_ups.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/plan_of_care_disciplines.dart';

/// "Request LVN to follow" (task list 1.6).
void main() {
  QuestionWrapper question() => QuestionWrapper(
          question: QuestionDataModel.fromJson({
        'question_type_id': 470773008,
        'type': 'STATIC',
        'question_type': 'COMPREHENSIVE',
        'title': 'Frequency/Duration',
        'questions': [
          {
            'question_id': 1,
            'type': 'STATIC',
            'title': '',
            'options': [
              {'index': 0, 'label': 'RN', 'value': '01-04-2027,01-06-2027', 'selected': true},
              {'index': 1, 'label': '', 'value': '', 'selected': false},
            ],
          },
        ],
      }));

  test('reads who follows up and the assistants, by lead', () {
    final followUps = disciplineFollowUpsFrom([
      {
        'discipline': 'RN',
        'employeeTypeId': 1,
        'followUp': {'employeeId': 202, 'name': 'Brandon Richardson', 'abbreviation': 'LVN', 'assistant': true},
        'assistants': [
          {'employeeId': 202, 'name': 'Brandon Richardson', 'abbreviation': 'LVN'},
          {'employeeId': 203, 'name': 'Ann Lee', 'abbreviation': 'LVN'},
        ],
      },
      {'discipline': 'PT', 'employeeTypeId': 2, 'followUp': null, 'assistants': []},
    ]);
    expect(followUps.keys, ['RN', 'PT']);
    expect(followUps['RN']!.assistantFollows, isTrue);
    expect(followUps['RN']!.assistants.map((a) => a.name), ['Brandon Richardson', 'Ann Lee']);
    expect(followUps['PT']!.followUp, isNull);
    expect(followUps['PT']!.assistantFollows, isFalse);
    expect(disciplineFollowUpsFrom(null), isEmpty);
  });

  test('the named assistant is saved as the third option and goes with the request', () {
    final q = question();
    final group = frequencyGroups(q.subQuestionWrappers).single;
    group.requestFollow = true;
    expect(group.followAssistantId, isNull);

    group.setFollowAssistant(202, name: 'Brandon Richardson');
    expect(group.followAssistantId, 202);
    final saved = q.subQuestionWrappers.first.toJson()['options'] as List;
    expect(saved[2], containsPair('value', '202'));
    expect(saved[2], containsPair('label', 'Brandon Richardson'));
    expect(saved[2], containsPair('selected', true));

    group.setFollowAssistant(203, name: 'Ann Lee');
    expect(group.followAssistantId, 203);

    // Unticking the request unnames the assistant.
    group.requestFollow = false;
    expect(group.followAssistantId, isNull);
    group.requestFollow = true;
    group.setFollowAssistant(202, name: 'Brandon Richardson');
    group.setFollowAssistant(null);
    expect(group.followAssistantId, isNull);
  });
}
