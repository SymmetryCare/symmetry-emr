import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/discontinued_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_popup.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/physician_order/physician_order_screen.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

Future<void> _pump(WidgetTester tester, Widget dialog) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    // Test-only: wide fallback font overflows, and google_fonts can't
    // fetch Fira Sans offline.
    if (text.contains('overflowed') || text.contains('google_fonts') ||
        text.contains('GoogleFonts') || text.contains('FiraSans')) {
      return;
    }
    onError?.call(details);
  };
  addTearDown(() => FlutterError.onError = onError);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => FormBuilderProvider()),
      ChangeNotifierProvider(create: (_) => SideDrawerProvider()),
      ChangeNotifierProvider(create: (_) => EMRNavigationController()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto'),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showDialog<void>(context: context, builder: (_) => dialog),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _expectPhysicianOrder(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  // The rebuilt screen, not the OASIS form.
  expect(find.text('HOME HEALTH PHYSICIAN ORDERS'), findsOneWidget);
  expect(find.byType(PhysicianOrderScreen), findsOneWidget);
  expect(find.byType(OasisFormMapper), findsNothing);
}

void main() {
  testWidgets(
      'Discontinued Medications: medication name opens the Physician Order form',
      (tester) async {
    await _pump(tester, const DiscontinuedMedicationPopup());
    expect(find.text('Discontinued Medications'), findsOneWidget);
    await tester.tap(find.text('Apixaban (Eliquis) 5 Mg Tablet'));
    await _expectPhysicianOrder(tester);
  });

  for (final target in [
    'Duplicate Therapy:',
    'Moderate Interaction:',
    'No Abuse/Dependency Potential',
    'Assess the risk to the patient and take action as needed',
  ]) {
    testWidgets('Drug Interactions: "$target" opens the Physician Order form',
        (tester) async {
      await _pump(tester, const DrugInteractionPopup());
      await tester.tap(find.textContaining(target));
      await _expectPhysicianOrder(tester);
    });
  }

  testWidgets('Physician Order: picking a physician fills the details; '
      'Submit with missing details warns and stays open', (tester) async {
    await _pump(tester, const DiscontinuedMedicationPopup());
    await tester.tap(find.text('Apixaban (Eliquis) 5 Mg Tablet'));
    await _expectPhysicianOrder(tester);

    await tester.tap(find.text('(Select)').first);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.tap(find.text('Dr. Sarah Patel').last);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('1295847361'), findsOneWidget); // NPI
    expect(find.text('925-555-0175'), findsOneWidget); // phone

    await tester.ensureVisible(find.text('Submit'));
    await tester.tap(find.text('Submit'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(StatusPopup), findsOneWidget);
    expect(find.text('Some details are missing'), findsOneWidget);
    expect(find.byType(PhysicianOrderScreen), findsOneWidget);
  });

  testWidgets('Drug Interactions: Done starts the visit flow (no visit → '
      'warning), the interactions stay open', (tester) async {
    await _pump(tester, const DrugInteractionPopup());
    await tester.tap(find.text('Done'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('No visit to start'), findsOneWidget);
    expect(find.text('Drug Interactions'), findsOneWidget);
  });
}
