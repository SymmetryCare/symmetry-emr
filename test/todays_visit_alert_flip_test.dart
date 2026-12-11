import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';

EmrPatientVisitModel _visit(int id, VisitAlerts alerts) => EmrPatientVisitModel(
      treatmentPause: '',
      visitId: id,
      patientId: 7,
      patientName: 'Daniel Scott',
      patientImgUrl: '',
      primaryDiagnosis: 'Asthma',
      visitTypeName: 'RECERT',
      isAuthorized: true,
      visiteDateTimeFrom: '',
      visitDateTimeTo: '',
      isVisitCompleted: false,
      isVisitMissed: false,
      onWay: false,
      isRescheduled: false,
      rescheduledAt: null,
      visitCharge: 55,
      alerts: alerts,
    );

ClinicianAlertData _alert(int id, String type, String body, {int? visitId}) => ClinicianAlertData(
      alertId: id,
      alertHeading: body,
      alertBody: body,
      alertType: type,
      alertResolve: false,
      createdAt: '',
      clinicians: const [],
      visitId: visitId,
    );

void main() {
  testWidgets('legend shows the three alert kinds', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: VisitAlertLegend())));
    expect(find.text('Patient Alert'), findsOneWidget);
    expect(find.text('Visit Alert'), findsOneWidget);
    expect(find.text('Discipline Alert'), findsOneWidget);
  });

  testWidgets("each dot flips to its own kind's alerts; Review resolves each and turns back", (tester) async {
    VisitAlertsCleared.reset();
    final visit = _visit(42, VisitAlerts(patientAlert: false, visitAlert: true, disciplineAlert: true));
    final loaded = <VisitAlertKind>[];
    final resolved = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          resolveAlert: (id) async {
            resolved.add(id);
            return null;
          },
          loadAlerts: (k) async {
            loaded.add(k);
            return switch (k) {
              VisitAlertKind.visit => [
                  _alert(1, 'visit', 'Gate code is 156234#', visitId: 42),
                  _alert(3, 'visit', 'Dog in the yard', visitId: 42),
                  _alert(9, 'visit', 'Other visit only', visitId: 99), // not this visit
                ],
              VisitAlertKind.discipline => [_alert(2, 'discipline', 'Assess 30 second sit to stand')],
              VisitAlertKind.patient => const <ClinicianAlertData>[],
            };
          },
          front: (context, flip) => SizedBox(
            height: 80,
            child: Row(children: [
              const Text('Daniel Scott'),
              VisitAlertDots(
                kinds: VisitAlertsCleared.shownKinds(visit.visitId, visit.patientId, visit.alerts),
                onTap: flip,
              ),
            ]),
          ),
        ),
      ),
    ));

    // The discipline dot: only the discipline alert.
    await tester.tap(find.byKey(const ValueKey('alert-dot-discipline')));
    await tester.pumpAndSettle();
    expect(loaded, [VisitAlertKind.discipline]);
    expect(find.text('Daniel Scott'), findsNothing);
    expect(find.text('Discipline Alert'), findsOneWidget);
    expect(find.text('Assess 30 second sit to stand'), findsOneWidget);
    expect(find.text('Gate code is 156234#'), findsNothing);

    // Review resolves it; it was the only one, so the card turns back and the dot goes.
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(resolved, [2]);
    expect(find.text('Daniel Scott'), findsOneWidget);
    expect(find.byKey(const ValueKey('alert-dot-discipline')), findsNothing);
    expect(find.byKey(const ValueKey('alert-dot-visit')), findsOneWidget);

    // The visit dot: only this visit's visit alerts.
    await tester.tap(find.byKey(const ValueKey('alert-dot-visit')));
    await tester.pumpAndSettle();
    expect(find.text('Visit Alert'), findsOneWidget);
    expect(find.text('Gate code is 156234#'), findsOneWidget);
    expect(find.text('Other visit only'), findsNothing);
    expect(find.text('1 of 2'), findsOneWidget);

    // Review removes it; the next one shows, and it is the only one left.
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Gate code is 156234#'), findsNothing);
    expect(find.text('Dog in the yard'), findsOneWidget);
    expect(find.text('1 of 2'), findsNothing);
    expect(find.byType(AlertPageIndicator), findsNothing);

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(resolved, [2, 1, 3]);
    expect(find.text('Daniel Scott'), findsOneWidget);
    expect(find.byKey(const ValueKey('alert-dot-visit')), findsNothing);
  });

  testWidgets('a failed Review keeps the alert and says so', (tester) async {
    VisitAlertsCleared.reset();
    final visit = _visit(47, VisitAlerts(patientAlert: true, visitAlert: false, disciplineAlert: false));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          resolveAlert: (_) async => 'Request failed (500)',
          loadAlerts: (_) async => [_alert(51, 'patient', 'Call before arrival')],
          front: (context, flip) =>
              TextButton(onPressed: () => flip(VisitAlertKind.patient), child: const Text('Row')),
        ),
      ),
    ));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Call before arrival'), findsOneWidget);
    expect(find.text('Request failed (500)'), findsOneWidget);
    expect(VisitAlertsCleared.shownKinds(47, 7, visit.alerts), [VisitAlertKind.patient]);
  });

  test('cleared kinds hide until the server drops them, then show again for a new alert', () {
    VisitAlertsCleared.reset();
    final t0 = DateTime(2026, 12, 11, 9);
    final both = VisitAlerts(patientAlert: true, visitAlert: true, disciplineAlert: false);
    VisitAlertsCleared.clear(42, 7, VisitAlertKind.patient, now: t0);
    // Patient alerts are the patient's: hidden on every one of their visits.
    expect(VisitAlertsCleared.shownKinds(42, 7, both, now: t0), [VisitAlertKind.visit]);
    expect(VisitAlertsCleared.shownKinds(43, 7, both, now: t0), [VisitAlertKind.visit]);
    // Another patient is not touched.
    expect(VisitAlertsCleared.shownKinds(50, 8, both, now: t0), [VisitAlertKind.patient, VisitAlertKind.visit]);
    // The reload no longer reports it: the entry is dropped...
    final none = VisitAlerts(patientAlert: false, visitAlert: true, disciplineAlert: false);
    expect(VisitAlertsCleared.shownKinds(42, 7, none, now: t0), [VisitAlertKind.visit]);
    // ...so a later patient alert shows again.
    expect(VisitAlertsCleared.shownKinds(42, 7, both, now: t0), [VisitAlertKind.patient, VisitAlertKind.visit]);

    // A visit alert is cleared for its visit only.
    VisitAlertsCleared.clear(42, 7, VisitAlertKind.visit, now: t0);
    expect(VisitAlertsCleared.shownKinds(42, 7, both, now: t0), [VisitAlertKind.patient]);
    expect(VisitAlertsCleared.shownKinds(43, 7, both, now: t0), [VisitAlertKind.patient, VisitAlertKind.visit]);
    // After a while the server decides again.
    expect(
      VisitAlertsCleared.shownKinds(42, 7, both, now: t0.add(VisitAlertsCleared.keepFor + const Duration(seconds: 1))),
      [VisitAlertKind.patient, VisitAlertKind.visit],
    );

    // A new alert of the kind was added here: it shows at once.
    VisitAlertsCleared.clear(42, 7, VisitAlertKind.visit, now: t0);
    VisitAlertsCleared.reopen(VisitAlertKind.visit);
    expect(VisitAlertsCleared.shownKinds(42, 7, both, now: t0), [VisitAlertKind.patient, VisitAlertKind.visit]);
  });

  testWidgets('a failed load says so and Close turns back', (tester) async {
    final visit = _visit(43, VisitAlerts(patientAlert: true, visitAlert: false, disciplineAlert: false));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          loadAlerts: (_) async => null,
          front: (context, flip) =>
              TextButton(onPressed: () => flip(VisitAlertKind.patient), child: const Text('Row')),
        ),
      ),
    ));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.text('Patient Alert'), findsOneWidget);
    expect(find.textContaining("Couldn't load"), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Row'), findsOneWidget);
  });

  testWidgets('several alerts show a page indicator; tapping a dot slides to that alert', (tester) async {
    final visit = _visit(44, VisitAlerts(patientAlert: true, visitAlert: false, disciplineAlert: false));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          loadAlerts: (_) async => [
            _alert(11, 'patient', 'Call before arrival'),
            _alert(12, 'patient', 'Do not ring the bell'),
            _alert(13, 'patient', 'Gate code 1234'),
          ],
          front: (context, flip) =>
              TextButton(onPressed: () => flip(VisitAlertKind.patient), child: const Text('Row')),
        ),
      ),
    ));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertPageIndicator), findsOneWidget);
    expect(find.text('Call before arrival'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('alert-page-2')));
    await tester.pumpAndSettle();
    expect(find.text('Gate code 1234'), findsOneWidget);
    expect(find.text('Call before arrival'), findsNothing);
    expect(find.text('3 of 3'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('alert-page-1')));
    await tester.pumpAndSettle();
    expect(find.text('Do not ring the bell'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('a single alert shows no page indicator', (tester) async {
    final visit = _visit(45, VisitAlerts(patientAlert: true, visitAlert: false, disciplineAlert: false));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          loadAlerts: (_) async => [_alert(21, 'patient', 'Call before arrival')],
          front: (context, flip) =>
              TextButton(onPressed: () => flip(VisitAlertKind.patient), child: const Text('Row')),
        ),
      ),
    ));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    expect(find.text('Call before arrival'), findsOneWidget);
    expect(find.byType(AlertPageIndicator), findsNothing);
  });

  testWidgets('swiping left and right moves between alerts', (tester) async {
    final visit = _visit(46, VisitAlerts(patientAlert: true, visitAlert: false, disciplineAlert: false));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitAlertFlipCard(
          visit: visit,
          loadAlerts: (_) async => [
            _alert(31, 'patient', 'Call before arrival'),
            _alert(32, 'patient', 'Do not ring the bell'),
          ],
          front: (context, flip) =>
              TextButton(onPressed: () => flip(VisitAlertKind.patient), child: const Text('Row')),
        ),
      ),
    ));
    await tester.tap(find.text('Row'));
    await tester.pumpAndSettle();
    final swipe = find.byKey(const ValueKey('alert-swipe'));

    await tester.drag(swipe, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.text('Do not ring the bell'), findsOneWidget);
    expect(find.text('2 of 2'), findsOneWidget);

    // Already on the last one: another left swipe stays put.
    await tester.drag(swipe, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);

    await tester.drag(swipe, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(find.text('Call before arrival'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
  });
}
