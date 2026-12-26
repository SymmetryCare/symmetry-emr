import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/outstanding_docs.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';

PhysicianOrderData _task(int formId, int ptId, String name, String date,
        {int supply = 0}) =>
    PhysicianOrderData(
      patientFormId: formId,
      supplyOrderId: supply,
      formType: name,
      formDate: date,
      status: 'needs_correction',
      patient: PhysicianOrderPatientData(
          ptId: ptId, name: 'P', mrn: 0, chartNo: 1, fkPtPrimaryDiagnosis: 0),
      clinician: PhysicianOrderStaffData(
          staffId: 1, name: 'C', imgurl: '', color: '', abbreviation: ''),
      statusHistory: const [],
    );

SummaryVisit _visit(int visitId, int ptId, String type, DateTime? from,
        {int? formId}) =>
    SummaryVisit(
      visitId: visitId,
      patientId: ptId,
      patientName: 'P',
      mrn: '',
      imgUrl: '',
      visitType: type,
      from: from,
      to: null,
      dueAt: null,
      patientFormId: formId,
    );

void main() {
  group('lateDocs', () {
    test('this patient only, no duplicates, skips Need Correction forms', () {
      final docs = lateDocs([
        _visit(1, 7, 'SN Visit', DateTime(2026, 12, 1, 9, 30), formId: 50),
        _visit(1, 7, 'SN Visit', DateTime(2026, 12, 1, 9, 30), formId: 50),
        _visit(2, 8, 'Other patient', DateTime(2026, 12, 1)),
        _visit(3, 7, 'PT Eval', DateTime(2026, 12, 2), formId: 10),
        _visit(4, 7, '', null),
      ], 7, exclude: {10});
      expect(docs.map((d) => d.label), ['SN Visit (12/01/2026)', 'Visit']);
      expect(docs.first.patientFormId, 50);
      expect(docs.last.patientFormId, isNull);
      expect(docs.every((d) => d.status == OutstandingDocStatus.late), isTrue);
    });

    test('discharge forms without a visit are each listed (task 2.5)', () {
      SummaryVisit form(int id, String name) => SummaryVisit.fromJson({
            'visitId': null,
            'patientId': 7,
            'visitType': name,
            'patientFormId': id,
            'formDate': '2027-01-14T00:00:00Z',
          });
      final docs = lateDocs([
        form(91, 'OASIS RN Discharge (Non-Visit)'),
        form(92, 'Physical Therapy Discharge Summary (Non-Visit)'),
        form(92, 'Physical Therapy Discharge Summary (Non-Visit)'),
      ], 7);
      expect(docs.map((d) => d.label), [
        'OASIS RN Discharge (Non-Visit) (01/14/2027)',
        'Physical Therapy Discharge Summary (Non-Visit) (01/14/2027)',
      ]);
      expect(docs.map((d) => d.patientFormId), [91, 92]);
      expect(docs.every((d) => d.visitId == null), isTrue);
    });
  });

  group('needCorrectionDocs', () {
    test('keeps this patient only, drops supply orders and duplicates', () {
      final docs = needCorrectionDocs([
        _task(10, 7, 'OASIS Start of Care', '2025-04-12'),
        _task(10, 7, 'OASIS Start of Care', '2025-04-12'),
        _task(11, 8, 'Other patient', '2025-04-12'),
        _task(12, 7, 'Order Supply', '2025-04-12', supply: 3),
        _task(13, 7, 'SN Visit', ''),
      ], 7);
      expect(docs.map((d) => d.patientFormId), [10, 13]);
      expect(docs.first.label, 'OASIS Start of Care (04/12/2025)');
      expect(docs.last.label, 'SN Visit');
      expect(docs.every((d) => d.status == OutstandingDocStatus.needCorrection),
          isTrue);
    });
  });

  group('pendingDocs', () {
    test('started, unsubmitted forms only', () {
      final docs = pendingDocs({
        'filled': [
          {'patient_form_id': 1, 'formName': 'SN Discharge', 'status': 'IN_PROGRESS', 'form_date': '2025-08-28T00:00:00Z'},
          {'patient_form_id': 2, 'formName': 'Submitted', 'status': 'SUBMITTED_BY_CLINICIAN'},
          {'patient_form_id': 3, 'formName': 'In correction', 'status': 'NEEDS_CORRECTION'},
          {'patient_form_id': 4, 'formName': 'Excluded', 'status': 'IN_PROGRESS'},
          {
            'patient_form_id': 5, 'formName': 'All sections done', 'status': '',
            'subForms': [{'status': true}, {'status': true}],
          },
          {
            'patient_form_id': 6, 'formName': 'Half done', 'status': '',
            'subForms': [{'status': true}, {'status': false}],
          },
        ],
        'unfilled': [
          {'patient_form_id': -1, 'formName': 'Not started'},
        ],
      }, exclude: {4});
      expect(docs.map((d) => d.patientFormId), [1, 6]);
      expect(docs.first.label, 'SN Discharge (08/28/2025)');
      expect(docs.last.label, 'Half done');
    });

    test('empty / odd responses', () {
      expect(pendingDocs(const {}), isEmpty);
      expect(pendingDocs({'filled': 'x'}), isEmpty);
    });
  });

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
  }

  testWidgets('loads rows, opens a form, reloads after', (tester) async {
    var loads = 0;
    final opened = <int?>[];
    await pump(
      tester,
      PatientChartScreen(
        patientId: 7,
        chartId: 1,
        episodeId: 2,
        loadDocs: (_, {required patientId, required chartId, required episodeId}) async {
          loads++;
          expect((patientId, chartId, episodeId), (7, 1, 2));
          return [
            OutstandingDoc(patientFormId: 10, formName: 'OASIS Start of Care', date: DateTime(2025, 4, 12), status: OutstandingDocStatus.needCorrection),
            OutstandingDoc(patientFormId: 11, formName: 'SN Discharge', date: DateTime(2025, 8, 28), status: OutstandingDocStatus.pending),
            OutstandingDoc(patientFormId: 12, formName: 'SN Visit', date: DateTime(2026, 12, 1), status: OutstandingDocStatus.late),
          ];
        },
        openDoc: (_, doc) async => opened.add(doc.patientFormId),
      ),
    );
    await tester.pumpAndSettle();
    expect(loads, 1);
    expect(find.text('Need Correction - 1'), findsOneWidget);
    expect(find.text('Late Documentation - 1'), findsOneWidget);
    expect(find.text('Pending - 1'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing); // + removed (user, 2026-12-08)
    // Need Correction, then Late, then Pending.
    final y = [for (final t in ['Need Correction - 1', 'Late Documentation - 1', 'Pending - 1']) tester.getTopLeft(find.text(t)).dy];
    expect(y[0] < y[1] && y[1] < y[2], isTrue);

    await tester.tap(find.text('SN Visit (12/01/2026)'));
    await tester.pumpAndSettle();
    expect(opened, [12]);
    expect(loads, 2);

    await tester.tap(find.text('SN Discharge (08/28/2025)'));
    await tester.pumpAndSettle();
    expect(opened, [12, 11]);
    expect(loads, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reloads when the episode changes', (tester) async {
    final episodes = <int>[];
    Widget screen(int ep) => PatientChartScreen(
          patientId: 7,
          chartId: 1,
          episodeId: ep,
          loadDocs: (_, {required patientId, required chartId, required episodeId}) async {
            episodes.add(episodeId);
            return const [];
          },
        );
    await pump(tester, screen(2));
    await tester.pumpAndSettle();
    await pump(tester, screen(3));
    await tester.pumpAndSettle();
    expect(episodes, [2, 3]);
    expect(find.text('No outstanding documentation'), findsOneWidget);
  });

  testWidgets('error state retries', (tester) async {
    var fail = true;
    await pump(
      tester,
      PatientChartScreen(
        patientId: 7,
        chartId: 1,
        episodeId: 2,
        loadDocs: (_, {required patientId, required chartId, required episodeId}) async {
          if (fail) throw StateError('boom');
          return const [];
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load outstanding documentation.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No outstanding documentation'), findsOneWidget);
  });

  testWidgets('active authorization + View Old Auth dialog', (tester) async {
    final today = DateTime.now();
    await pump(
      tester,
      PatientChartScreen(
        docs: const [],
        authorizations: ChartAuthorizations(
          active: [
            ChartAuthorization(
              number: 2,
              addedAt: '12/1/2026, 9:00 AM',
              addedBy: 'Henry, Rebecca',
              lastUpdated: '12/05/2026',
              effectiveStart: today.subtract(const Duration(days: 5)),
              effectiveEnd: today.add(const Duration(days: 50)),
              authorized: 6,
              used: 1,
              remaining: 5,
              isActive: true,
            ),
          ],
          old: [
            ChartAuthorization(
              number: 1,
              addedAt: '6/1/2026, 9:00 AM',
              addedBy: '',
              effectiveStart: DateTime(2026, 6, 1),
              effectiveEnd: DateTime(2026, 7, 30),
              authorized: 4,
              used: 4,
              remaining: 0,
            ),
          ],
        ),
      ),
    );
    expect(find.text('Last updated: 12/05/2026'), findsOneWidget);
    expect(find.text('Added 12/1/2026, 9:00 AM By Henry, Rebecca'), findsOneWidget);
    expect(find.text('Active Authorization:'), findsOneWidget);
    await tester.tap(find.text('View Old Auth'));
    await tester.pumpAndSettle();
    expect(find.text('Authorization #1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('several active auths: oldest first, View Old Auth under the last',
      (tester) async {
    final today = DateTime.now();
    ChartAuthorization auth(int number, {int startedDaysAgo = 5}) => ChartAuthorization(
          number: number,
          addedAt: '12/3/2026, 10:59 PM',
          addedBy: 'Mendoza, Ryan',
          effectiveStart: today.subtract(Duration(days: startedDaysAgo)),
          effectiveEnd: today.add(const Duration(days: 50)),
          authorized: 4,
          used: 0,
          remaining: 4,
          isActive: true,
        );
    await pump(
      tester,
      PatientChartScreen(
        docs: const [],
        // Newest first, as the screenshot showed them; #1 started earliest.
        authorizations: ChartAuthorizations(
          active: [auth(4), auth(3), auth(1, startedDaysAgo: 20), auth(2)],
        ),
      ),
    );
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Authorization #1'), lessThan(y('Authorization #2')));
    expect(y('Authorization #2'), lessThan(y('Authorization #3')));
    expect(y('Authorization #3'), lessThan(y('Authorization #4')));
    expect(find.text('View Old Auth'), findsOneWidget);
    expect(y('View Old Auth'), greaterThan(y('Authorization #4')));
    // Centred under the list: the button's centre lines up with the cards'.
    final button = find.ancestor(
        of: find.text('View Old Auth'), matching: find.byType(ElevatedButton));
    final card = find.byType(ChartAuthorizationCard).last;
    expect(tester.getCenter(button).dx,
        moreOrLessEquals(tester.getCenter(card).dx, epsilon: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state', (tester) async {
    await pump(tester, const PatientChartScreen(docs: [], authorizations: ChartAuthorizations.empty));
    expect(find.text('No outstanding documentation'), findsOneWidget);
    expect(find.text('No active authorization'), findsOneWidget);
    expect(find.text('View Old Auth'), findsNothing);
  });
}
