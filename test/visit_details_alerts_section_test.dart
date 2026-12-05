import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_details_alerts_section.dart';

void main() {
  testWidgets('shows sample alerts; Add Alert adds one on top', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SizedBox(width: 700, child: VisitDetailsAlertsSection(visitId: 5))),
    ));

    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Visit Alert :'), findsOneWidget);
    expect(find.text('Patient Alert :'), findsOneWidget);

    await tester.tap(find.text('Add Alert'));
    await tester.pumpAndSettle();
    expect(find.byType(AddVisitAlertDialog), findsOneWidget);

    // Empty text is refused.
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(find.text('Please enter the alert'), findsOneWidget);

    await tester.tap(find.text('Discipline Alert'));
    await tester.enterText(find.byType(TextField), 'Assess 30 second sit to stand');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.byType(AddVisitAlertDialog), findsNothing);
    expect(find.text('Discipline Alert :'), findsOneWidget);
    expect(find.text('Assess 30 second sit to stand'), findsOneWidget);
  });
}
