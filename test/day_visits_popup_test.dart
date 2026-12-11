import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/day_visits_popup.dart';

PendingVisitsPopupData _pending(String date) => PendingVisitsPopupData(
      date: date,
      visits: [
        PendingVisitItemData(
          visitId: 1,
          patientId: 1,
          patientName: 'Pat Pending',
          patientImgUrl: '',
          primaryDiagnosis: '',
          visitTypeName: 'Revisit',
          visitDate: '12/01/2026',
          timeFrom: '09:00',
          timeTo: '10:00',
          completionPercentage: 40,
        ),
      ],
    );

List<CompletedVisitsPopupData> _completed() => [
      CompletedVisitsPopupData(
        visitId: 2,
        patientId: 2,
        patientName: 'Carl Completed',
        patientImgUrl: '',
        primaryDiagnosis: '',
        visitTypeName: 'SOC',
        visitDate: '12/01/2026',
        timeFrom: '11:00',
        timeTo: '12:00',
        completionPercentage: 100,
      ),
    ];

void main() {
  final loadedDates = <String>[];

  Future<void> pump(WidgetTester tester, DayVisitsTab tab) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DayVisitsPopup(
          day: DateTime(2026, 12, 1),
          initialTab: tab,
          pendingCount: 1,
          completedCount: 1,
          pendingLoader: (_, date) async {
            loadedDates.add(date);
            return _pending(date);
          },
          completedLoader: (_, date) async {
            loadedDates.add(date);
            return _completed();
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('title is the date and both tabs are there', (tester) async {
    await pump(tester, DayVisitsTab.pending);

    expect(find.text('December 1'), findsOneWidget);
    expect(find.text('Completed Visits'), findsNothing);
    expect(find.text('Pending (1)'), findsOneWidget);
    expect(find.text('Completed (1)'), findsOneWidget);
    expect(loadedDates, contains('2026-12-01'));
  });

  testWidgets('clicking the pending count opens on the Pending tab',
      (tester) async {
    await pump(tester, DayVisitsTab.pending);

    expect(find.text('Pat Pending'), findsOneWidget);
    expect(find.text('Carl Completed'), findsNothing);

    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Carl Completed'), findsOneWidget);
  });

  testWidgets('clicking the completed count opens on the Completed tab',
      (tester) async {
    await pump(tester, DayVisitsTab.completed);

    expect(find.text('Carl Completed'), findsOneWidget);
    expect(find.text('Pat Pending'), findsNothing);

    await tester.tap(find.text('Pending (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Pat Pending'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
