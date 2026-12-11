
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/new_visit_request_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_request_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';

RequestVisitData _visit(int id, String name, String type, String note) =>
    RequestVisitData(
      visitId: id,
      ptId: id,
      mrn: 1045500 + id,
      patientName: name,
      patientImage: '',
      patientGenderId: 1,
      genderName: id.isEven ? 'Female' : 'Male',
      patientAge: 60 + id,
      primaryDiagnosisId: 1,
      primaryDiagnosisName: 'Peripheral Neuropathy',
      visitType: type,
      visitTimeframeFrom: '2026-12-10T09:00:00',
      visitTimeframeTo: '2026-12-12T17:00:00',
      requestType: id.isEven ? 'Coverage' : 'New Patient',
      isZone: 'Yes',
      zoneId: 1,
      zoneName: 'Zone 1',
      patientAddress: '1200 Wilshire Blvd, Los Angeles, CA 90017',
      distance: 3.2,
      visitNote: note,
      visitCharge: 150,
      visitList: const [],
    );

final _data = RequestVisitResponseData(todaysDate: '2026-12-09', visits: [
  _visit(1, 'Linda Ortiz', 'SOC', ''),
  _visit(2, 'Aaron Wang', 'Revisit', 'Patient asks to call before arriving.'),
  _visit(3, 'Daniel Murphy', 'Recert', ''),
  _visit(4, 'Arjun Kelly', 'Revisit', ''),
]);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
        fontFamily: AppFont.family, splashFactory: InkRipple.splashFactory),
    home: Scaffold(backgroundColor: Colors.black26, body: child),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('New Visit Request: rows and buttons use the dialog text style',
      (tester) async {
    await _pump(tester, NewVisitRequestPopup(debugData: _data));

    expect(find.text('Linda Ortiz'), findsOneWidget);
    expect(find.text('Visit Type:'), findsNWidgets(4));
    final approve = tester.widget<Text>(find.text('Approve').first);
    final value = tester.widget<Text>(find.text('Peripheral Neuropathy').first);
    // Buttons share the row font (EmrDialogText), not a size of their own.
    expect(approve.style!.fontSize, closeTo(value.style!.fontSize!, 0.01));
    expect(approve.style!.fontWeight, FontWeight.w600);
    expect(find.text('Approve all'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Approve and Reject popups fit their content with compact spacing',
      (tester) async {
    final v = _data.visits.first;
    await _pump(
      tester,
      VisitRequestApprovePopup(
        visitId: v.visitId,
        onRefresh: () {},
        patientName: v.patientName,
        mrn: v.mrn,
        patientAge: v.patientAge,
        genderName: v.genderName,
        primaryDiagnosisName: v.primaryDiagnosisName,
        patientAddress: v.patientAddress,
        visitType: v.visitType,
        requestType: v.requestType!,
        visitTimeframeFrom: v.visitTimeframeFrom,
        visitTimeframeTo: v.visitTimeframeTo,
      ),
    );
    final approveQuestion =
        find.text('Are you sure you want to approve the request?');
    final timeframe = find.text('12/10/2026 - 12/12/2026');
    final close = find.widgetWithIcon(IconButton, Icons.close);
    final approve = find.widgetWithText(CustomElevatedButton, 'Approve');
    expect(tester.widget<Text>(approveQuestion).style!.fontWeight, FontWeight.w600);
    expect(
        tester.getTopLeft(approveQuestion).dy - tester.getBottomLeft(close).dy,
        inInclusiveRange(16, 24));
    expect(tester.getTopLeft(approve).dy - tester.getBottomLeft(timeframe).dy,
        inInclusiveRange(16, 24));
    expect(tester.takeException(), isNull);

    await _pump(
        tester, VisitRequestRejectPopup(visitId: v.visitId, onRefresh: () {}));
    final rejectQuestion =
        find.text('Are you sure you want to reject the\nrequest?');
    final note = find.byType(TextField);
    final reject = find.widgetWithText(CustomElevatedButton, 'Reject');
    expect(find.text('Reason for Rejection'), findsOneWidget);
    expect(tester.getTopLeft(rejectQuestion).dy - tester.getBottomLeft(close).dy,
        inInclusiveRange(16, 24));
    expect(tester.getTopLeft(reject).dy - tester.getBottomLeft(note).dy,
        inInclusiveRange(16, 24));

    final initialHeight =
        tester.getBottomLeft(reject).dy - tester.getTopLeft(close).dy;
    await tester.tap(reject);
    await tester.pumpAndSettle();
    expect(find.text('Please select a reason'), findsOneWidget);
    expect(tester.getBottomLeft(reject).dy - tester.getTopLeft(close).dy,
        greaterThan(initialHeight));
    expect(tester.takeException(), isNull);
  });
}
