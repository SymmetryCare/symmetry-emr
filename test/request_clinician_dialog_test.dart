import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/request_clinician_dialog.dart';

void main() {
  testWidgets('Request for Clinician: checks fields, then sends', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: RequestClinicianButton(discipline: 'PT'))),
    ));

    await tester.tap(find.text('Request for Clinician'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestClinicianDialog), findsOneWidget);
    expect(find.text('Select Clinician'), findsOneWidget);
    expect(find.text('Select Discipline'), findsOneWidget);
    expect(find.text('PT'), findsOneWidget); // preselected discipline

    // Save with nothing filled shows what is missing and stays open.
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Please select a clinician'), findsOneWidget);
    expect(find.text('Please select a request type'), findsOneWidget);
    expect(find.text('Please enter a reason'), findsOneWidget);

    // Pick a PT clinician.
    await tester.tap(find.text('Select').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wiley Carter').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('This visit only'));
    await tester.enterText(find.byType(TextField), 'Clinician on leave');
    await tester.pump();

    await tester.tap(find.text('Save'));
    // Not pumpAndSettle: the success popup closes itself after 3 s.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(RequestClinicianDialog), findsNothing);
    expect(find.text('Request Sent'), findsOneWidget);
    await tester.pumpAndSettle(); // let it close
  });
}
