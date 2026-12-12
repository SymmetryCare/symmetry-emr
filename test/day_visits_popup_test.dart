import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/day_visits_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/timesheet_visit_parts.dart';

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
          status: 'Pending',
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
        status: 'Completed',
        paid: true,
      ),
    ];

void main() {
  final loadedDates = <String>[];
  final openedVisits = <int>[];

  Future<void> pump(WidgetTester tester, DayVisitsTab tab,
      {int pendingCount = 1, int completedCount = 1, int completedRows = 1}) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DayVisitsPopup(
          day: DateTime(2026, 12, 1),
          initialTab: tab,
          pendingCount: pendingCount,
          completedCount: completedCount,
          pendingLoader: (_, date) async {
            loadedDates.add(date);
            return _pending(date);
          },
          completedLoader: (_, date) async {
            loadedDates.add(date);
            return [for (var i = 0; i < completedRows; i++) ..._completed()];
          },
          onOpenVisit: openedVisits.add,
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

  testWidgets('each row shows its status and whether it is paid',
      (tester) async {
    await pump(tester, DayVisitsTab.pending);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
    // The date has the calendar SVG, not the old Material icon.
    expect(find.byType(TimesheetDateIcon), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today), findsNothing);

    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('the tab count is the number of rows listed', (tester) async {
    await pump(tester, DayVisitsTab.completed,
        pendingCount: 0, completedCount: 3, completedRows: 8);
    expect(find.text('Completed (8)'), findsOneWidget);
    expect(find.byType(Scrollbar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a row opens that visit', (tester) async {
    openedVisits.clear();
    await pump(tester, DayVisitsTab.pending);
    await tester.tap(find.text('Pat Pending'));
    await tester.pumpAndSettle();
    expect(openedVisits, [1]);

    await tester.tap(find.text('Completed (1)'));
    await tester.pumpAndSettle();
    // Anywhere on the row, not only the name.
    await tester.tap(find.text('Paid'));
    await tester.pumpAndSettle();
    expect(openedVisits, [1, 2]);
  });

  testWidgets('the dialog is bigger but fits the window', (tester) async {
    await pump(tester, DayVisitsTab.pending);
    // 1280 x 900 window: the full 600 x 640 dialog; inside its 30 px side
    // padding the list is 540 x 490 (was 420 x 370 in the 480 x 520 one).
    expect(tester.getSize(find.byType(TabBarView)), const Size(540, 490));
    expect(tester.takeException(), isNull);

    // A short window: the dialog shrinks to fit instead of overflowing.
    tester.view.physicalSize = const Size(700, 520);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(TabBarView)).height, 480 - 150);
    expect(tester.takeException(), isNull);
  });
}
