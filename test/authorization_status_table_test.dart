import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/authorization_status_table.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';

void main() {
  testWidgets('shows real authorization data and searches the full list',
      (tester) async {
    final rows = [
      for (var index = 1; index <= 10; index++)
        SummaryAuth(
          patientId: index,
          patientName: 'Patient $index',
          mrn: '${1000 + index}',
          imgUrl: '',
          insurance: 'Insurance $index',
          status: 'not_submitted',
        ),
    ];
    SummaryAuth? opened;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 710,
          height: 470,
          child: AuthorizationStatusTable(
            rows: rows,
            patients: [
              AssignedPatientData(
                patientId: 1,
                dob: '1960-12-05',
                primaryDiagnosis: 'Recorded diagnosis',
                authStatus: AssignedPatientAuthStatusData(authRemaining: '0'),
              ),
            ],
            onOpenPatient: (row) => opened = row,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    for (final heading in [
      'Patient Name',
      'Current Auth',
      'Requested Auth',
      'Visits without Auth',
      'Auth Status',
    ]) {
      expect(find.text(heading).hitTestable(), findsOneWidget);
    }
    expect(find.textContaining('12/05/1960'), findsOneWidget);
    expect(find.text('Recorded diagnosis'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(tester.getCenter(find.text('0')).dx,
        closeTo(tester.getCenter(find.text('Current Auth')).dx, 1));
    expect(find.text('Not submitted'), findsWidgets);
    expect(find.text('—'), findsWidgets);

    await tester.fling(find.byType(ListView), const Offset(0, -320), 1300);
    await tester.pumpAndSettle();
    expect(find.text('Patient 10').hitTestable(), findsOneWidget);
    expect(find.text('Current Auth').hitTestable(), findsOneWidget);

    final search = find.byType(TextField);
    await tester.enterText(search, 'PATIENT 1001');
    await tester.pumpAndSettle();
    expect(find.text('Patient 1').hitTestable(), findsOneWidget);
    expect(find.text('Patient 10'), findsNothing);
    await tester.tap(find.text('Patient 1'));
    expect(opened, same(rows.first));

    await tester.enterText(search, 'missing');
    await tester.pumpAndSettle();
    expect(find.text('No matching patients.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Patient 1').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
