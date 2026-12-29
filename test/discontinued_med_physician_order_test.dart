import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/discontinued_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_popup.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/physician_order/physician_order_screen.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Answers from [answers] by the end of the path; no request leaves the test.
class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.answers);
  final Map<String, (int, Object?)> answers;
  final asked = <String>[];
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? b, Future<void>? c) async {
    asked.add(o.uri.toString());
    final path = o.uri.path;
    final hit = answers.entries.where((e) => path.endsWith(e.key)).firstOrNull?.value;
    return ResponseBody.fromString(jsonEncode(hit?.$2 ?? {'message': 'Cannot GET $path'}), hit?.$1 ?? 404,
        headers: {'content-type': ['application/json']});
  }
}

final _server = _FakeServer({
  '/patient-medications/discontinued': (200, {
    'data': [
      {'id': 1, 'name': 'Apixaban (Eliquis)', 'dose': '5 Mg Tablet', 'status': 'discontinued', 'discontinuedDate': '2026-12-01'},
    ],
  }),
  '/patient-medications/interactions': (200, {
    'status': 'incomplete',
    'notChecked': ['Fish oil'],
    'source': {'name': 'Drug database'},
    'interactions': [
      {'type': 'drug_drug', 'severity': 'moderate', 'drugA': 'Drug A', 'drugB': 'Drug B', 'label': 'Bleeding risk',
       'mechanism': 'Both slow clotting.', 'effects': 'Bleeding.', 'management': 'Watch for bruising.'},
      {'type': 'duplicate_therapy', 'drugA': 'Drug C', 'drugB': 'Drug D', 'label': 'Same drug class', 'detail': 'Both are the same class.'},
    ],
  }),
});

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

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
          builder: (context) {
            Api(context);
            Api.dio.httpClientAdapter = _server;
            return TextButton(
              onPressed: () =>
                  showDialog<void>(context: context, builder: (_) => dialog),
              child: const Text('open'),
            );
          },
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await _settle(tester);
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
    await _pump(tester, const DiscontinuedMedicationPopup(ptId: 1));
    expect(find.text('Discontinued Medications'), findsOneWidget);
    await tester.tap(find.text('Apixaban (Eliquis) 5 Mg Tablet'));
    await _expectPhysicianOrder(tester);
  });

  testWidgets('Drug Interactions: groups close, an interaction opens its full '
      'text, Create Order opens the Physician Order form', (tester) async {
    await _pump(tester, const DrugInteractionPopup(ptId: 1));
    expect(find.textContaining('Not checked: Fish oil.'), findsOneWidget);
    // Most serious first; closed interactions show only the drugs and why.
    expect(tester.getTopLeft(find.text('Duplicate Therapy (1)')).dy,
        lessThan(tester.getTopLeft(find.text('Moderate (1)')).dy));
    expect(find.text('Bleeding risk'), findsOneWidget);
    expect(find.textContaining('Watch for bruising.'), findsNothing);
    expect(find.text('Create Order'), findsNothing);

    await tester.tap(find.text('Moderate (1)'));
    await tester.pump();
    expect(find.text('Bleeding risk'), findsNothing);
    expect(find.text('Same drug class'), findsOneWidget);
    await tester.tap(find.text('Collapse all'));
    await tester.pump();
    expect(find.text('Same drug class'), findsNothing);
    await tester.tap(find.text('Expand all'));
    await tester.pump();

    await tester.tap(find.text('Bleeding risk'));
    await tester.pump(const Duration(milliseconds: 300));
    for (final text in ['Both slow clotting.', 'Bleeding.', 'Watch for bruising.']) {
      expect(find.textContaining(text), findsOneWidget);
    }
    expect(find.byType(PhysicianOrderScreen), findsNothing);
    await tester.ensureVisible(find.text('Create Order'));
    await tester.tap(find.text('Create Order'));
    await _expectPhysicianOrder(tester);
  });

  testWidgets('Physician Order: picking a physician fills the details; '
      'Submit with missing details warns and stays open', (tester) async {
    await _pump(tester, const DiscontinuedMedicationPopup(ptId: 1));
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
    await _pump(tester, const DrugInteractionPopup(ptId: 1));
    await tester.tap(find.text('Done'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('No visit to start'), findsOneWidget);
    expect(find.text('Drug Interactions'), findsOneWidget);
  });
}
