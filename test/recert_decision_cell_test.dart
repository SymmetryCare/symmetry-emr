import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/case_confidence_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/recert_decision_cell.dart';

const _reason = 'Wound care and teaching for a new catheter.';

Map<String, dynamic> _row({Object? decisions}) => {
      'patient_form_id': 9,
      'form_id': 72,
      'patient': {'pt_id': 77, 'name': 'Test Patient'},
      'clinician': null,
      'date_of_submission': null,
      'recertDecisions': decisions,
    };

final _decisions = {
  'chartId': 1,
  'episodeNo': 1,
  'leadDiscipline': 'RN',
  'recertOasis': {'visitId': 5, 'discipline': 'RN', 'date': '2027-02-12T09:00:00.000Z'},
  'disciplines': [
    {
      'discipline': 'RN',
      'decision': 'RECERT',
      'reason': _reason,
      'decidedByName': 'Ann Nurse',
      'decidedAt': '2027-02-10T18:00:00.000Z',
    },
    {
      'discipline': 'OT',
      'decision': 'DISCHARGE',
      'reason': null,
      'dischargeDate': '2027-02-14',
    },
  ],
};

Future<void> _pump(WidgetTester tester, RecertDecisionCell cell) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 128, child: cell),
        ),
      ),
    ));

RecertDecisionCell _cell() => RecertDecisionCell(
    decisions:
        CaseConferenceData.fromJson(_row(decisions: _decisions)).recertDecisions);

void main() {
  test('a row with empty fields is still read', () {
    final row = CaseConferenceData.fromJson(_row());
    expect(row.patient.name, 'Test Patient');
    expect(row.dateOfSubmission, '');
    expect(row.clinician.name, '');
    expect(row.recertDecisions, isNull);
    expect(CaseConferenceData.fromJson({}).patient.name, 'Unknown patient');
    // No discipline has decided yet.
    expect(
        CaseConferenceData.fromJson(_row(decisions: {'disciplines': []}))
            .recertDecisions,
        isNull);
  });

  testWidgets('hover opens the reason and leaving closes it', (tester) async {
    await _pump(tester, _cell());
    expect(find.text('Recert  RN', findRichText: true), findsOneWidget);
    expect(find.text('Discharge  OT', findRichText: true), findsOneWidget);
    expect(find.text(_reason), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    await mouse.moveTo(tester.getCenter(find.byType(RecertDecisionCell)));
    await tester.pumpAndSettle();
    expect(find.text(_reason), findsOneWidget);
    expect(find.text('Ann Nurse, 02/10/2027'), findsOneWidget);
    expect(find.text('No reason given'), findsOneWidget);
    expect(find.text('Discharge date: 02/14/2027'), findsOneWidget);
    expect(find.text('Recert OASIS: RN visit on 02/12/2027'), findsOneWidget);

    // Moving onto the card keeps it open.
    await mouse.moveTo(tester.getCenter(find.text(_reason)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(_reason), findsOneWidget);

    await mouse.moveTo(const Offset(700, 500));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(_reason), findsNothing);
  });

  testWidgets('a tap opens the reason and a tap elsewhere closes it',
      (tester) async {
    await _pump(tester, _cell());
    await tester.tap(find.text('Recert  RN', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text(_reason), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(_reason), findsOneWidget);
    await tester.tapAt(const Offset(700, 500));
    await tester.pumpAndSettle();
    expect(find.text(_reason), findsNothing);
  });

  testWidgets('no decision', (tester) async {
    await _pump(tester, const RecertDecisionCell());
    expect(find.text('Not decided'), findsOneWidget);
    await _pump(tester, const RecertDecisionCell(decision: 'Recert'));
    expect(find.text('Recert', findRichText: true), findsOneWidget);
  });
}
