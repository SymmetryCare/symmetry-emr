import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/router/emr_routes.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/patient_schedule_home.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

PatientDailyVisitData _visit(int id) => PatientDailyVisitData(
      visitId: id,
      timeFrom: '09:00',
      timeTo: '10:00',
      status: 'Scheduled',
      visitTypeName: 'Revisit',
      discipline: DailyVisitDisciplineData(
          employeeTypeId: 1, name: 'RN', abbreviation: 'RN', color: '#2E7D32'),
      clinician: DailyVisitClinicianData(employeeId: 1, name: 'Ann Nurse'),
    );

Future<EMRNavigationController> _pump(WidgetTester tester, int id) async {
  final nav = EMRNavigationController();
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: nav,
    child: MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 500, child: ScheduleVisitCard(visit: _visit(id))),
      ),
    ),
  ));
  return nav;
}

void main() {
  testWidgets('tapping a Schedule tab visit opens its Visit Details',
      (tester) async {
    final nav = await _pump(tester, 42);
    await tester.tap(find.text('Ann Nurse'));
    await tester.pump();
    expect(nav.isViewingChartVisit, isTrue);
    expect(nav.chartVisitId, 42);
    // The calendar's Visit Details (under the chart) stays closed.
    expect(nav.isViewingVisit, isFalse);
  });

  testWidgets('a visit without an id does nothing', (tester) async {
    final nav = await _pump(tester, 0);
    await tester.tap(find.text('Ann Nurse'));
    await tester.pump();
    expect(nav.isViewingChartVisit, isFalse);
  });

  test('chart visit: close, reset, snapshot/restore, URL name', () {
    final nav = EMRNavigationController()..openChartVisit(7);
    final snap = nav.snapshot();
    nav.closeChartVisit();
    expect(nav.isViewingChartVisit, isFalse);
    nav.restore(snap);
    expect(nav.isViewingChartVisit, isTrue);
    expect(nav.chartVisitId, 7);
    nav.reset();
    expect(nav.isViewingChartVisit, isFalse);
    expect(nav.chartVisitId, 0);
    // Stacks above the patient chart, and round-trips through the URL.
    expect(EmrOverlay.chartVisit.index, greaterThan(EmrOverlay.patient.index));
    expect(EmrOverlay.fromSlug('chart-visit'), EmrOverlay.chartVisit);
  });
}
