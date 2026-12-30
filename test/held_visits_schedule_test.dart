import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/waiting_for_signature.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/patient_schedule_home.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// Task 3.3: a visit held by a Physician Order on the patient's Schedule tab.
Map<String, dynamic> _row({Object? clinician, Object? heldFor}) => {
      'visitId': 7,
      'visitDate': '2027-01-05T09:00:00.000Z',
      'timeFrom': '09:00 AM',
      'timeTo': '10:00 AM',
      'status': 'pending',
      'visitTypeName': 'PT Evaluation',
      'discipline': {'employeeTypeId': 3, 'name': 'Physical Therapist', 'abbreviation': 'PT', 'color': '#2E7D32'},
      'clinician': clinician,
      'isEpisodeStart': false,
      'is2nd30DayStart': false,
      'heldForOrderFormId': heldFor,
    };

const _ann = {'employeeId': 4, 'name': 'Ann Nurse', 'imgUrl': null};

Future<void> _pump(WidgetTester tester, PatientDailyVisitData visit) =>
    tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EMRNavigationController(),
      child: MaterialApp(
        home: Scaffold(body: SizedBox(width: 500, child: ScheduleVisitCard(visit: visit))),
      ),
    ));

void main() {
  test('a held visit has no clinician and is waiting for the signature', () {
    final daily = PatientDailyVisitData.fromJson(_row(heldFor: 500));
    expect(daily.waitingForSignature, isTrue);
    expect(daily.clinician.name, 'Waiting for signature');
    final month = PatientScheduleVisitData.fromJson(_row(heldFor: 500));
    expect(month.waitingForSignature, isTrue);
    expect(month.clinician.name, 'Waiting for signature');
  });

  test('a visit with no clinician for another reason is Unassigned', () {
    final daily = PatientDailyVisitData.fromJson(_row());
    expect(daily.waitingForSignature, isFalse);
    expect(daily.clinician.name, 'Unassigned');
    expect(PatientScheduleVisitData.fromJson(_row()).clinician.name, 'Unassigned');
  });

  test('a normal visit keeps its clinician', () {
    final daily = PatientDailyVisitData.fromJson(_row(clinician: _ann));
    expect(daily.waitingForSignature, isFalse);
    expect(daily.clinician.name, 'Ann Nurse');
    expect(daily.clinician.employeeId, 4);
    expect(daily.discipline.abbreviation, 'PT');
  });

  test('missing fields do not throw', () {
    expect(PatientDailyVisitData.fromJson({'visitId': 1}).clinician.name, 'Unassigned');
    expect(PatientScheduleVisitData.fromJson({'visitId': 1}).discipline.color, '');
  });

  testWidgets('the card says Waiting for signature with an hourglass', (tester) async {
    await _pump(tester, PatientDailyVisitData.fromJson(_row(heldFor: 500)));
    expect(find.text('Waiting for signature'), findsOneWidget);
    expect(find.byType(WaitingForSignatureIcon), findsOneWidget);
    expect(find.byType(Image), findsNothing); // no contact icon
    expect(tester.takeException(), isNull);
  });

  testWidgets('a normal card has no hourglass', (tester) async {
    await _pump(tester, PatientDailyVisitData.fromJson(_row(clinician: _ann)));
    expect(find.text('Ann Nurse'), findsOneWidget);
    expect(find.byType(WaitingForSignatureIcon), findsNothing);
  });

  testWidgets('Visit Details note fits a narrow column', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SizedBox(width: 220, child: WaitingForSignatureNote())),
    ));
    expect(find.text('Waiting for signature'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
