import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_details_alerts_section.dart';

ClinicianAlertData _alert(int id, String type, String body, {int? visitId, bool resolved = false}) =>
    ClinicianAlertData(
      alertId: id,
      alertHeading: 'Heading $id',
      alertBody: body,
      alertType: type,
      alertResolve: resolved,
      createdAt: '',
      clinicians: const [],
      priority: 'High',
      visitId: visitId,
    );

void main() {
  final byKind = {
    VisitAlertKind.patient: [_alert(1, 'patient', 'Dog in the backyard'), _alert(2, 'patient', 'Old', resolved: true)],
    VisitAlertKind.visit: [_alert(3, 'visit', 'Gate code 1234', visitId: 50), _alert(4, 'visit', 'Other visit', visitId: 51)],
    VisitAlertKind.discipline: [_alert(5, 'discipline', 'Use the gait belt')],
  };

  test("shows this visit's alerts: open ones first, the reviewed ones below as history", () {
    final shown = visitDetailsAlerts(byKind, 50);
    expect([for (final a in shown) a.data.alertId], [1, 3, 5, 2]);
  });

  testWidgets('lists the alerts loaded from the API', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitDetailsAlertsSection(
          visitId: 50,
          patientId: 10,
          loadAlerts: (k) async => byKind[k],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Dog in the backyard'), findsOneWidget);
    expect(find.text('Gate code 1234'), findsOneWidget);
    expect(find.text('Use the gait belt'), findsOneWidget);
    expect(find.text('Other visit'), findsNothing);
    // The reviewed one stays, with its badge.
    expect(find.text('Old'), findsOneWidget);
    expect(find.text('Reviewed'), findsOneWidget);
  });

  testWidgets('Delete asks, then removes the alert', (tester) async {
    final deleted = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitDetailsAlertsSection(
          visitId: 50,
          patientId: 10,
          loadAlerts: (k) async => byKind[k],
          deleteAlertOverride: (a) async {
            deleted.add(a.alertId);
            return true;
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // Every alert has Delete, the reviewed one too.
    expect(find.byTooltip('Delete'), findsNWidgets(4));
    await tester.tap(find.byTooltip('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(deleted, [2]);
    expect(find.text('Old'), findsNothing);
    expect(find.byTooltip('Delete'), findsNWidgets(3));
  });

  testWidgets('says so when the visit has no alerts', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VisitDetailsAlertsSection(visitId: 50, patientId: 10, loadAlerts: (_) async => const []),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No alerts for this visit.'), findsOneWidget);
  });
}
