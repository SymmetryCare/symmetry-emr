import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/medications_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_tablet_popup.dart';

/// Answers from [answers] by the end of the path; no request leaves the test.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.answers);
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

const _meds = {
  'data': [
    {'id': 7, 'name': 'Warfarin', 'dose': '2.5 mg', 'route': 'Oral', 'frequency': 'Daily', 'status': 'active',
     'specialInstructions': 'Same time each day', 'startDate': '2026-12-01'},
    {'id': 8, 'name': 'Aspirin', 'status': 'discontinued', 'endDate': '2026-12-18', 'reason': 'Bleeding'},
  ],
};
const _info = {
  'status': 'available',
  'name': 'Warfarin',
  'brandNames': ['Coumadin', 'Jantoven'],
  'classification': 'Anticoagulant',
  'teaching': 'Watch for bleeding.',
  'sections': [
    {'title': 'What is this medicine used for?', 'text': 'It helps prevent clots.'},
    {'title': 'When to talk to a doctor', 'text': 'Any unusual bleeding.'},
  ],
  'source': {'name': 'Drug database', 'updatedAt': '2026-12-05'},
};

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<FakeServer> _pump(WidgetTester tester, Widget child, {(int, Object?)? info}) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  final server = FakeServer({
    if (info != null) '/information': info,
    '/patient-medications': (200, _meds),
  });
  tester.view.physicalSize = const Size(1500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(builder: (context) {
        Api(context);
        Api.dio.httpClientAdapter = server;
        return SingleChildScrollView(child: child);
      }),
    ),
  ));
  await _settle(tester);
  return server;
}

const _chart = MedicationsScreen(patientId: 1, chartId: 1, episodeId: 1);

void main() {
  testWidgets('chart: the "i" opens the information sheet, not the details', (tester) async {
    await _pump(tester, _chart, info: (200, _info));
    await tester.tap(find.byType(MedicationInfoButton));
    await _settle(tester);
    expect(find.byType(MedicationTabletPopup), findsNothing);
    expect(find.text('Medication Information'), findsOneWidget);
    expect(find.textContaining('Coumadin, Jantoven'), findsOneWidget);
    expect(find.text('It helps prevent clots.'), findsOneWidget);
    expect(find.text('Source: Drug database. Updated 12/05/2026.'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await _settle(tester);
    expect(find.text('Medication Information'), findsNothing);
  });

  testWidgets('chart: a row opens the details, view only', (tester) async {
    await _pump(tester, _chart, info: (200, _info));
    await tester.tap(find.text('Warfarin'));
    await _settle(tester);
    expect(find.byType(MedicationTabletPopup), findsOneWidget);
    for (final text in ['Same time each day', 'Anticoagulant', 'Watch for bleeding.']) {
      expect(find.textContaining(text, findRichText: true), findsOneWidget);
    }
    for (final button in ['Hold', 'Change', 'Discontinue']) {
      expect(find.text(button), findsNothing);
    }
    await tester.tap(find.text('Close'));
    await _settle(tester);
    expect(find.byType(MedicationTabletPopup), findsNothing);

    await tester.tap(find.textContaining('Discontinued'));
    await _settle(tester);
    await tester.tap(find.text('Aspirin'));
    await _settle(tester);
    expect(find.textContaining('12/18/2026 - Bleeding', findRichText: true), findsOneWidget);
  });

  testWidgets('Plan of Care: the details keep Hold, Change and Discontinue, also '
      'without the endpoint', (tester) async {
    await _pump(tester, MedicationTabletPopup(med: PocMedicationData.fromJson(_meds['data']![0]), ptId: 1));
    for (final button in ['Hold', 'Change', 'Discontinue']) {
      expect(find.text(button), findsOneWidget);
    }
    expect(find.text('Close'), findsNothing);
    expect(find.textContaining('Not available yet', findRichText: true), findsNWidgets(2));
  });

  testWidgets('a long teaching text scrolls; the buttons stay on screen', (tester) async {
    await _pump(tester, _chart, info: (200, {..._info, 'teaching': 'Watch for bleeding. ' * 600}));
    await tester.tap(find.text('Warfarin'));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('Close')).dy, lessThan(900));
  });

  for (final (name, answer, text, retry) in [
    ('no endpoint', null, kMedicationInfoUnavailable, false),
    ('nothing on this drug', (200, {'status': 'not_found'}), kNoMedicationInfo, false),
    ('request fails', (500, {'message': 'Drug database error'}), 'Drug database error', true),
  ]) {
    testWidgets('information sheet: $name', (tester) async {
      final server = await _pump(tester, const MedicationInfoButton(medicationId: 7, name: 'Warfarin'), info: answer);
      await tester.tap(find.byType(MedicationInfoButton));
      await _settle(tester);
      expect(find.text(text), findsOneWidget);
      expect(find.text('Try again'), retry ? findsOneWidget : findsNothing);
      if (retry) {
        server.answers['/information'] = (200, _info);
        await tester.tap(find.text('Try again'));
        await _settle(tester);
        expect(find.text('It helps prevent clots.'), findsOneWidget);
      }
    });
  }
}
