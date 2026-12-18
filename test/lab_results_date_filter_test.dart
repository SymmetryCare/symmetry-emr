import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_chart_records.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/lab_results_screen.dart';

void main() {
  testWidgets('Lab Results lays out with the Date pill and filters by date', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    EmrDataCache.put<List<LabResultItem>>('chart:lab:1:2:3', [
      LabResultItem(id: 1, testName: 'Hemoglobin', panel: 'CBC', resultValue: '13', flag: 'normal',
          collectedAt: now.subtract(const Duration(days: 2))),
      LabResultItem(id: 2, testName: 'Sodium', panel: 'BMP', resultValue: '150', flag: 'high',
          collectedAt: now.subtract(const Duration(days: 60))),
    ]);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: LabResultsScreen(patientId: 1, chartId: 2, episodeId: 3),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('Sodium'), findsOneWidget);

    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('Sodium'), findsNothing);
  });

  testWidgets('date chips: one per lab day, above the panel chips, one click filters', (tester) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    EmrDataCache.put<List<LabResultItem>>('chart:lab:4:5:6', [
      LabResultItem(id: 1, testName: 'Hemoglobin', panel: 'CBC', resultValue: '13', flag: 'normal',
          collectedAt: DateTime(2026, 10, 31, 9, 15)),
      LabResultItem(id: 2, testName: 'Glucose', panel: 'BMP', resultValue: '99', flag: 'normal',
          collectedAt: DateTime(2026, 10, 31, 9, 20)),
      LabResultItem(id: 3, testName: 'Sodium', panel: 'BMP', resultValue: '150', flag: 'high',
          collectedAt: DateTime(2026, 10, 29, 8, 0)),
    ]);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: LabResultsScreen(patientId: 4, chartId: 5, episodeId: 6),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Newest day first, and the date row sits above the panel row.
    final oct31 = find.text('Oct 31, 2026');
    final oct29 = find.text('Oct 29, 2026');
    expect(find.text('All dates'), findsOneWidget);
    expect(oct31, findsOneWidget);
    expect(oct29, findsOneWidget);
    expect(tester.getTopLeft(oct31).dx, lessThan(tester.getTopLeft(oct29).dx));
    expect(tester.getTopLeft(oct31).dy, lessThan(tester.getTopLeft(find.text('All')).dy));

    await tester.tap(oct29);
    await tester.pumpAndSettle();
    expect(find.text('Sodium'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
    expect(find.text('Glucose'), findsNothing);
    // The range pill stays plain "Date" while a day chip is picked.
    expect(find.text('Date'), findsOneWidget);

    await tester.tap(find.text('All dates'));
    await tester.pumpAndSettle();
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('Sodium'), findsOneWidget);
  });
}
