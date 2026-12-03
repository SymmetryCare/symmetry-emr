import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/patients_alerts_screen.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

void main() {
  for (final w in [1000.0, 1600.0]) {
    testWidgets('alerts screen tabs render at $w', (tester) async {
      tester.view.physicalSize = Size(w, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final nav = EMRNavigationController()
        ..openPatientDetail(const EMRSelectedPatient(
          patientId: 1, name: 'John Scott', initials: 'JS', avatarBgValue: 0,
          avatarTextValue: 0, mrn: '', episode: '', physician: '',
          diagnosis: '', insurance: '', authorization: '', status: '',
          chartId: 0, episodeId: 0,
        ))
        ..openAlerts();

      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: nav,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: PatientsAlertsScreen(
              ptId: 1,
              alertsOverride: samplePatientAlerts,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Patient tab (default)
      expect(find.text('Patient Alerts'), findsOneWidget);
      expect(find.text('Visit Alerts'), findsOneWidget);
      expect(find.text('Discipline Alerts'), findsOneWidget);
      expect(find.text('Alert #1:'), findsOneWidget);
      expect(find.text('Alert #2:'), findsOneWidget);
      expect(find.text('Gate code is 012345#'), findsOneWidget);
      expect(find.text('Add Alert'), findsOneWidget);

      // Visit tab
      await tester.tap(find.text('Visit Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('SOC'), findsOneWidget);
      expect(find.text('RECERT'), findsOneWidget);
      expect(find.text('Visit# 2'), findsNWidgets(2));
      expect(find.text('05/08/2024'), findsNWidgets(2));
      expect(find.text('9:00AM-11:00AM'), findsNWidgets(2));
      expect(find.text('Get NOMNC Signed'), findsOneWidget);

      // Discipline tab
      await tester.tap(find.text('Discipline Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('Kia Smith'), findsOneWidget);
      expect(find.text('PT'), findsOneWidget);
      expect(find.text('Measure blood glucose every visit'), findsOneWidget);

      // Delete removes the row (sample data path)
      await tester.tap(find.byTooltip('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Kia Smith'), findsNothing);

      // Breadcrumb "John Scott" closes the alerts screen
      await tester.tap(find.text('John Scott'));
      expect(nav.isViewingAlerts, isFalse);
    });
  }
}
