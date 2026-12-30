import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_type_change.dart';

/// Task 19 (client call 28 Dec 2026): the last visit follows the Recert/DC
/// decision, and the EMR says the new visit type after the decision is saved.
void main() {
  final window = (from: DateTime(2027, 2, 1), to: DateTime(2027, 2, 5));

  // The answer in docs/last-visit-recert-dc-backend-spec.md.
  final body = {
    'message': 'Saved',
    'recertOasis': {
      'visitId': 501,
      'discipline': 'RN',
      'date': '2027-02-04T09:00:00',
      'converted': true,
    },
    'recertStatus': 'CONVERTED',
    'visitChanges': [
      {
        'visitId': 501,
        'discipline': 'RN',
        'date': '2027-02-04T09:00:00',
        'oldVisitType': 'Skilled Nursing Discharge Visit Note',
        'newVisitType': 'OASIS RN Recert',
      },
      {
        'visitId': 502,
        'discipline': 'PT',
        'date': '2027-02-03T09:00:00',
        'oldVisitType': 'OASIS PT Recert',
        'newVisitType': 'Physical Therapy Reassessment',
      },
    ],
  };

  DecisionSavedText text(Map<String, dynamic> body, String own) {
    final server = RecertOasisInfo.fromResponse(body);
    return recertSavedText(
      name: 'Test Patient',
      plan: planRecert(const [], window, discipline: own, server: server),
      changes: VisitTypeChange.listFrom(body),
      recertVisitId: server?.visitId,
    );
  }

  group('visitChanges in the save response', () {
    test('is read as sent, wrapped in data, and in snake case', () {
      expect(VisitTypeChange.listFrom(body), hasLength(2));
      expect(VisitTypeChange.listFrom({'data': body}), hasLength(2));
      final snake = VisitTypeChange.listFrom({
        'visit_changes': [
          {
            'visit_id': '7',
            'discipline': 'OT',
            'visit_date': '2027-02-02T09:00:00',
            'new_visit_type': 'Occupational Therapy Visit Note',
          }
        ]
      }).single;
      expect(snake.visitId, 7);
      expect(snake.label,
          'OT visit on 02/02/2027 is now Occupational Therapy Visit Note.');
    });

    test('is empty from a backend that does not send it, or sends no type', () {
      expect(VisitTypeChange.listFrom(null), isEmpty);
      expect(VisitTypeChange.listFrom({'message': 'Saved'}), isEmpty);
      expect(
          VisitTypeChange.listFrom({
            'visitChanges': [
              {'visitId': 1, 'newVisitType': null},
              'x',
            ]
          }),
          isEmpty);
    });
  });

  group('Marked As Recert', () {
    test("names the clinician's own visit once and lists the others", () {
      final t = text(body, 'RN');
      expect(t.message,
          'Test Patient is marked for recertification. Your RN visit on 02/04/2027 is now the Recert OASIS.');
      expect(t.items,
          ['PT visit on 02/03/2027 is now Physical Therapy Reassessment.']);
    });

    test('another discipline has the Recert OASIS: the own visit still changes',
        () {
      final t = text({
        'recertOasis': {
          'visitId': 501,
          'discipline': 'RN',
          'date': '2027-02-04T09:00:00',
          'converted': false,
        },
        'visitChanges': [
          {
            'visitId': 502,
            'discipline': 'PT',
            'date': '2027-02-03T09:00:00',
            'newVisitType': 'Physical Therapy Visit Note',
          }
        ],
      }, 'PT');
      expect(t.message,
          'Test Patient is marked for recertification. RN already has the Recert OASIS on 02/04/2027.');
      expect(t.items,
          ['PT visit on 02/03/2027 is now Physical Therapy Visit Note.']);
    });

    test('nothing changed: says so', () {
      final t = text({
        'recertOasis': {'discipline': 'RN'},
        'visitChanges': [],
      }, 'PT');
      expect(t.message,
          'Test Patient is marked for recertification. RN does the Recert OASIS, so none of your visits change.');
      expect(t.items, isEmpty);
    });

    test('without a known plan the changes are still listed', () {
      final t = recertSavedText(
          name: 'Test Patient',
          plan: null,
          changes: VisitTypeChange.listFrom(body),
          recertVisitId: 501);
      expect(t.message, 'Test Patient is marked for recertification.');
      expect(t.items, hasLength(2));
    });
  });
}
