import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/patient_chart_episode_dropdown.dart';

void main() {
  for (final w in [1000.0, 1600.0]) {
    testWidgets('outstanding docs + dropdown render at $w', (tester) async {
      tester.view.physicalSize = Size(w, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: const Scaffold(body: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [PatientChartEpisodeDropdown(), PatientChartScreen()],
        ))),
      ));
      expect(find.text('Outstanding Documentation:'), findsOneWidget);
      expect(find.text('Need Correction - 2'), findsOneWidget);
      expect(find.text('Pending - 1'), findsOneWidget);
      expect(find.text('OASIS Start of Care (4/12/2025)'), findsOneWidget);
      expect(find.text('Skilled Nursing Discharge Visit (8/28/2025)'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNWidgets(2));
      expect(find.text('Ch #1 Ep #1:04/29/2025-06/27/2025'), findsOneWidget);
      await tester.tap(find.text('Ch #1 Ep #1:04/29/2025-06/27/2025'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ch #1 Ep #2:06/28/2025-08/26/2025').last);
      await tester.pumpAndSettle();
      expect(find.text('Ch #1 Ep #2:06/28/2025-08/26/2025'), findsOneWidget);
      // Active Authorization + View Old Auth dialog
      expect(find.text('Active Authorization:'), findsOneWidget);
      expect(find.text('Authorization #2'), findsOneWidget);
      expect(find.text('Effective: 2/15/2025 - 7/5/2025'), findsOneWidget);
      await tester.tap(find.text('View Old Auth'));
      await tester.pumpAndSettle();
      expect(find.text('Authorization #1'), findsOneWidget);
      expect(find.text('Added 1/26/2025, 8:17:00 AM PST By Henry, Rebecca'), findsOneWidget);
      expect(find.text('Effective: 1/5/2025 - 7/5/2025'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Authorization #1'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PatientChartScreen(docs: [], showNoActiveAuth: true))));
    expect(find.text('No outstanding documentation'), findsOneWidget);
    expect(find.text('No active authorization'), findsOneWidget);
    expect(find.text('View Old Auth'), findsNothing);
    expect(find.text('Pending - 0'), findsNothing);
  });
}
