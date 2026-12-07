import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/ai_summary/ai_summary_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/patients_data_summary_popup.dart';

AiSummaryData _summary() => AiSummaryData.fromJson({
      'kind': 'patient',
      'title': 'Kathleen Perez',
      'subtitle': 'MRN 1045604',
      'generatedAt': '2026-12-07T10:00:00.000Z',
      'available': true,
      'overview': '88-year-old woman with dementia.',
      'sections': [
        {'heading': 'Medications', 'points': ['Warfarin 5 mg (high risk)', ' ']},
        {'heading': 'Empty', 'points': []},
        {'heading': 'Allergies', 'points': ['Penicillin (rash)']},
      ],
      'reason': null,
    });

Widget _host(Widget popup) => MaterialApp(home: Scaffold(body: popup));

void main() {
  test('fromJson keeps only sections with points', () {
    final s = _summary();
    expect(s.available, isTrue);
    expect(s.sections.map((x) => x.heading), ['Medications', 'Allergies']);
    expect(s.sections.first.points, ['Warfarin 5 mg (high risk)']);
    expect(s.isEmpty, isFalse);
    final off = AiSummaryData.fromJson({'available': false, 'reason': 'AI is not set up', 'sections': null});
    expect(off.available, isFalse);
    expect(off.reason, 'AI is not set up');
    expect(off.title, 'AI Summary');
  });

  testWidgets('shows a loader, then the summary in categories', (tester) async {
    final done = Completer<AiSummaryData>();
    await tester.pumpWidget(_host(PatientsDataSummaryPopup(title: 'Patient AI Summary', load: (_) => done.future)));
    expect(find.text('Writing the AI summary…'), findsOneWidget);

    done.complete(_summary());
    await tester.pumpAndSettle();
    expect(find.text('Kathleen Perez'), findsOneWidget);
    expect(find.text('MRN 1045604'), findsOneWidget);
    expect(find.text('88-year-old woman with dementia.'), findsOneWidget);
    expect(find.text('Medications'), findsOneWidget);
    expect(find.text('Penicillin (rash)'), findsOneWidget);
    expect(find.text('Open patient chart'), findsNothing);
  });

  testWidgets('says why there is no summary and tries again with refresh', (tester) async {
    final calls = <bool>[];
    await tester.pumpWidget(_host(PatientsDataSummaryPopup(load: (refresh) async {
      calls.add(refresh);
      return calls.length == 1
          ? AiSummaryData.fromJson({'available': false, 'reason': 'Nothing has been filled in on this form yet.'})
          : _summary();
    })));
    await tester.pumpAndSettle();
    expect(find.text('Nothing has been filled in on this form yet.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, [false, true]);
    expect(find.text('Medications'), findsOneWidget);
  });

  testWidgets('a failed call shows a message instead of a blank popup', (tester) async {
    await tester.pumpWidget(_host(PatientsDataSummaryPopup(load: (_) async => throw Exception('boom'))));
    await tester.pumpAndSettle();
    expect(find.text('Could not get the AI summary. Please try again.'), findsOneWidget);
  });

  testWidgets('Open patient chart shows why it could not open', (tester) async {
    await tester.pumpWidget(_host(PatientsDataSummaryPopup(
      load: (_) async => _summary(),
      onOpenChart: () async => 'This patient is not in your Patients list yet.',
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open patient chart'));
    await tester.pumpAndSettle();
    expect(find.text('This patient is not in your Patients list yet.'), findsOneWidget);
  });
}
