import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/authorization_request_data.dart';

/// Section 3 of the task list: verbal orders (3.2), visits held until the
/// order is signed (3.3) and extra visits waiting for authorization (3.4).
void main() {
  test('3.2: the orders list knows the verbal orders', () {
    final a = PhysicianOrdersAccess.fromJson({
      'patientFormIds': [12],
      'states': {'12': 'submitted'},
      'verbalOrders': [12, 'x', 9],
    });
    expect(a.verbal, {12, 9});
    expect(PhysicianOrdersAccess.fromJson({'patientFormIds': [5]}).verbal, isEmpty);
  });

  test('3.3: a held visit is marked "Waiting for signature"', () {
    expect(isHeldForSignature({'visitId': 7, 'heldForOrderFormId': 500}), isTrue);
    expect(isHeldForSignature({'visitId': 8, 'heldForOrderFormId': null}), isFalse);
    expect(isHeldForSignature({'visitId': 9}), isFalse);
    final v = ClinicianCalendarVisitData(visitId: 7, patientName: kWaitingForSignature, waitingForSignature: true);
    expect(v.copyWith(visitTypeName: 'x').waitingForSignature, isTrue);
    expect(ClinicianCalendarVisitData(visitId: 8).waitingForSignature, isFalse);
  });

  test('3.3: Add a New Discipline says how many visits wait for the signature', () {
    expect(
      waitingForSignatureCount({
        'visits': [
          {'visitId': 1, 'waitingForSignature': true},
          {'visitId': 2, 'waitingForSignature': false},
          {'visitId': 3},
        ],
      }),
      1,
    );
    expect(waitingForSignatureCount(null), 0);
    expect(waitingForSignatureMessage(1), startsWith('1 visit waits'));
    expect(waitingForSignatureMessage(2), startsWith('2 visits wait'));
  });

  group('3.4: authorization requests', () {
    test('reads the requests, dates in order', () {
      final rows = authorizationRequestsFromApi([
        {
          'id': 4,
          'discipline': 'PT',
          'dates': ['2027-01-07', '2027-01-05', 'bad'],
          'requestedVisits': 2,
          'authorizedVisits': 8,
          'plottedVisits': 8,
          'status': 'PENDING',
        },
        {'id': 0},
        'odd',
      ]);
      expect(rows, hasLength(1));
      final r = rows.single;
      expect(r.dates, [DateTime(2027, 1, 5), DateTime(2027, 1, 7)]);
      expect(r.title, 'PT: 2 extra visits');
      expect(r.datesLabel, '01/05/2027, 01/07/2027');
      expect(r.countsLabel, '8 authorized, 8 already plotted');
      expect(authorizationRequestsFromApi({'message': 'x'}), isEmpty);
    });

    test('approve needs visits and dates in order', () {
      final jan5 = DateTime(2027, 1, 5);
      final jan31 = DateTime(2027, 1, 31);
      expect(approveProblem(visits: '', from: jan5, to: jan31), isNotNull);
      expect(approveProblem(visits: '0', from: jan5, to: jan31), isNotNull);
      expect(approveProblem(visits: '4', from: null, to: jan31), isNotNull);
      expect(approveProblem(visits: '4', from: jan31, to: jan5), isNotNull);
      expect(approveProblem(visits: '4', from: jan5, to: jan31), isNull);
      expect(apiDay(jan5), '2027-01-05');
    });
  });
}
