import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_details_alerts_section.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/patients_alerts_screen.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

void main() {
  testWidgets('Add Alert starts on the chart tab and saves the selected type',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    Map<String, dynamic>? savedAlert;
    final mock = InterceptorsWrapper(onRequest: (request, handler) {
      final Object data;
      switch (request.path) {
        case '/alert/categories':
          data = [{'key': 'Safety'}];
        case '/alert/ByPatient/1/targets':
          data = {
            'visits': [
              {'visit_id': 42, 'label': 'Skilled Nursing Visit'},
            ],
            'disciplines': [
              {'discipline_id': 3, 'discipline': 'Nursing'},
            ],
          };
        case '/alert':
          expect(request.method, 'POST');
          savedAlert = Map<String, dynamic>.from(request.data as Map);
          data = {'alert_id': 1, ...savedAlert!};
        case '/alert/ByPatient/1/visit':
          data = [
            if (savedAlert != null) {'alert_id': 1, ...savedAlert!},
          ];
        default:
          data = [];
      }
      handler.resolve(Response(
        requestOptions: request,
        statusCode: 200,
        data: {'data': data},
      ));
    });

    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EMRNavigationController(),
      child: MaterialApp(
        home: Scaffold(body: Builder(builder: (context) {
          Api(context);
          Api.dio.interceptors.add(mock);
          return const PatientsAlertsScreen(ptId: 1);
        })),
      ),
    ));
    addTearDown(() => Api.dio.interceptors.remove(mock));
    await tester.pumpAndSettle();

    final dialog = find.byType(AddVisitAlertDialog);
    ChoiceChip typeChip(String label) => tester.widget<ChoiceChip>(
          find.widgetWithText(ChoiceChip, label),
        );

    await tester.tap(find.text('Add Alert'));
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    expect(typeChip('Patient Alert').selected, isTrue);
    expect(typeChip('Discipline Alert').selected, isFalse);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Visit Alert'));
    await tester.pumpAndSettle();
    expect(typeChip('Visit Alert').selected, isTrue);
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skilled Nursing Visit').last);
    await tester.pumpAndSettle();
    // Only the alert type and the text: no priority, category or heading.
    expect(find.text('Priority'), findsNothing);
    expect(find.text('Category'), findsNothing);
    expect(find.text('Heading'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Call before arrival');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(savedAlert, containsPair('fk_pt_id', 1));
    expect(savedAlert, containsPair('alert_type', 'visit'));
    expect(savedAlert, containsPair('visit_id', 42));
    expect(savedAlert, isNot(contains('discipline_id')));
    expect(savedAlert, containsPair('alert_body', 'Call before arrival'));
    for (final k in ['category', 'priority', 'alert_heading']) {
      expect(savedAlert, isNot(contains(k)));
    }
    expect(dialog, findsNothing);
    expect(find.text('Call before arrival'), findsOneWidget);

    await tester.tap(find.text('Add Alert'));
    await tester.pumpAndSettle();
    expect(typeChip('Visit Alert').selected, isTrue);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discipline Alerts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Alert'));
    await tester.pumpAndSettle();
    expect(typeChip('Discipline Alert').selected, isTrue);
  });

  testWidgets('Edit Alert locks the type and target and patches only the text',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    const updatedAt = '2026-12-28T12:00:00Z';
    final rows = {
      for (final tab in PatientAlertTab.values)
        tab: <String, dynamic>{
          'alert_id': tab.index + 1,
          'alert_type': tab.apiType,
          'alert_body': '${tab.label} original text',
          'updated_at': updatedAt,
          if (tab == PatientAlertTab.visit) ...{
            'visit_id': 42,
            'visit_type': 'SOC',
            'visit_type_name': 'Start of Care',
          },
          if (tab == PatientAlertTab.discipline) ...{
            'discipline_id': 3,
            'discipline': 'Nursing',
            'disciplineAbbreviation': 'RN',
          },
        },
    };
    final savedIds = <int>[];
    final mock = InterceptorsWrapper(onRequest: (request, handler) {
      final tab = PatientAlertTab.values.firstWhere((tab) =>
          request.path == '/alert/ByPatient/1/${tab.apiType}' ||
          request.path == '/alert/${tab.index + 1}');
      final row = rows[tab]!;
      if (request.method == 'PATCH') {
        expect(request.path, '/alert/${row['alert_id']}');
        expect(request.data, {
          'updated_at': updatedAt,
          'alert_body': '${tab.label} updated text',
        });
        row['alert_body'] = (request.data as Map)['alert_body'];
        savedIds.add(row['alert_id'] as int);
      } else {
        expect(request.method, 'GET');
        expect(request.path, '/alert/ByPatient/1/${tab.apiType}');
      }
      handler.resolve(Response(
        requestOptions: request,
        statusCode: 200,
        data: {'data': request.method == 'PATCH' ? row : [row]},
      ));
    });

    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EMRNavigationController(),
      child: MaterialApp(home: Scaffold(body: Builder(builder: (context) {
        Api(context);
        Api.dio.interceptors.add(mock);
        return const PatientsAlertsScreen(ptId: 1);
      }))),
    ));
    addTearDown(() => Api.dio.interceptors.remove(mock));
    await tester.pumpAndSettle();

    final dialog = find.byType(AddVisitAlertDialog);
    for (final tab in PatientAlertTab.values) {
      await tester.tap(find.text(tab.label));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      expect(find.text('Edit Alert'), findsOneWidget);
      final field = find.descendant(of: dialog, matching: find.byType(TextField));
      expect(tester.widget<TextField>(field).controller!.text,
          '${tab.label} original text');
      for (final chipTab in PatientAlertTab.values) {
        final chip = tester.widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, chipTab.kind.label));
        expect(chip.selected, chipTab == tab);
        expect(chip.onSelected, isNull);
      }
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      if (tab == PatientAlertTab.visit) {
        expect(find.text('SOC · Start of Care'), findsOneWidget);
      } else if (tab == PatientAlertTab.discipline) {
        expect(find.text('Nursing · RN'), findsOneWidget);
      }
      await tester.enterText(field, '${tab.label} updated text');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('${tab.label} updated text'), findsOneWidget);
    }
    expect(savedIds, [1, 2, 3]);
  });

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
      // No photo in the sample rows: initials show instead of a blank circle.
      expect(find.text('ET'), findsNWidgets(2));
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
