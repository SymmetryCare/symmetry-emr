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
      'Auth Status',
    ]) {
      expect(find.text(heading).hitTestable(), findsOneWidget);
    }
    expect(find.textContaining('12/05/1960'), findsOneWidget);
    expect(find.text('Recorded diagnosis'), findsOneWidget);
    // Row 1's Current Auth comes from authRemaining ('0'); Requested Auth
    // also shows 0 on every row, so check the first '0' only.
    expect(find.text('0'), findsWidgets);
    expect(tester.getCenter(find.text('0').first).dx,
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

  test('auth status colours', () {
    final cases = {
      'approved': AuthStatusText.approved,
      'Authorized': AuthStatusText.approved,
      'partially_approved': AuthStatusText.partial,
      'pending': AuthStatusText.pending,
      'In Review': AuthStatusText.pending,
      'submitted': AuthStatusText.submitted,
      'rejected': AuthStatusText.rejected,
      'Denied': AuthStatusText.rejected,
      'not_submitted': AuthStatusText.notSubmitted,
      'something else': AuthStatusText.notSubmitted,
    };
    cases.forEach((status, color) =>
        expect(AuthStatusText.colorFor(status), color, reason: status));
  });

  testWidgets('status shows as coloured text', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 710,
          height: 470,
          child: AuthorizationStatusTable(
            rows: [
              for (final (index, status) in [
                'approved',
                'pending',
                'rejected',
              ].indexed)
                SummaryAuth(
                  patientId: index,
                  patientName: 'Patient $index',
                  mrn: '$index',
                  imgUrl: '',
                  insurance: '',
                  status: status,
                ),
            ],
            patients: const [],
            onOpenPatient: (_) {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    Color colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;
    expect(colorOf('Approved'), AuthStatusText.approved);
    expect(colorOf('Pending'), AuthStatusText.pending);
    expect(colorOf('Rejected'), AuthStatusText.rejected);
    expect(find.byType(AuthStatusText), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('status filter sits on the right and narrows the list',
      (tester) async {
    SummaryAuth row(int id, String status) => SummaryAuth(
          patientId: id,
          patientName: 'Patient $id',
          mrn: '${2000 + id}',
          imgUrl: '',
          insurance: 'Ins',
          status: status,
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 900,
          height: 600,
          child: AuthorizationStatusTable(
            rows: [
              row(1, 'not_submitted'),
              row(2, 'pending'),
              row(3, 'approved'),
              row(4, 'partially_approved'),
            ],
            patients: const [],
            onOpenPatient: (_) {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Waiting for Auth'), findsNothing);
    expect(find.text('All Need Auth'), findsNothing);
    for (var id = 1; id <= 4; id++) {
      expect(find.text('Patient $id'), findsOneWidget);
    }
    // Search on the left, filter on the right.
    final filter = find.text('Status: All');
    // The filter's right edge lines up with the Auth Status column.
    final button =
        find.ancestor(of: filter, matching: find.byType(Container)).first;
    expect(tester.getTopRight(button).dx,
        closeTo(tester.getTopRight(find.text('Auth Status')).dx, 80));
    expect(tester.getCenter(filter).dx, greaterThan(600));
    expect(tester.getCenter(find.byType(TextField)).dx, lessThan(300));

    await tester.tap(filter);
    await tester.pumpAndSettle();
    final labels = [
      'Not submitted',
      'Pending',
      'Partially approved',
      'Approved'
    ];
    final ys = [
      for (final label in labels)
        tester
            .getCenter(find.descendant(
                of: find.byType(PopupMenuItem<String>),
                matching: find.text(label)))
            .dy
    ];
    expect(ys, orderedEquals([...ys]..sort()));
    await tester.tap(find.descendant(
        of: find.byType(PopupMenuItem<String>),
        matching: find.text('Pending')));
    await tester.pumpAndSettle();
    expect(find.text('Status: Pending'), findsOneWidget);
    expect(find.text('Patient 2'), findsOneWidget);
    expect(find.text('Patient 1'), findsNothing);
    expect(find.text('Patient 3'), findsNothing);

    await tester.tap(find.text('Status: Pending'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All statuses'));
    await tester.pumpAndSettle();
    for (var id = 1; id <= 4; id++) {
      expect(find.text('Patient $id'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
