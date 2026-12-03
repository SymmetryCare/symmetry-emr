import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_screen.dart';

void main() {
  for (final w in [1000.0, 1600.0]) {
    testWidgets('renders at $w without overflow', (tester) async {
      tester.view.physicalSize = Size(w, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: const Scaffold(body: SingleChildScrollView(child: Column(children: [PatientChartScreen()]))),
      ));
      expect(find.text('Need Correction - 2'), findsOneWidget);
      expect(find.text('Pending - 1'), findsOneWidget);
      expect(find.text('Authorization #2'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNWidgets(2));
      await tester.tap(find.text('View Old Auth'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
