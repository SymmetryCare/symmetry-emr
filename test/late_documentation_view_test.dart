import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/doc_filter_panel.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_documentation_view.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/emr_note_flip.dart';

/// A point in a calendar tile's blank space, right of the patient's name.
Offset _besideName(WidgetTester tester, String name) {
  final text = tester.getRect(find.text(name).hitTestable());
  return text.centerRight + const Offset(20, 0);
}

void main() {
  SummaryVisit visit(int id, String name, String date, String type,
          {int? patientId, String? note, String? urgency}) =>
      SummaryVisit.fromJson({
        'visitId': id,
        'patientId': patientId ?? id,
        'patientName': name,
        'mrn': id + 1000,
        'visitType': type,
        'visitDateTimeFrom': '${date}T09:00:00Z',
        'visitDateTimeTo': '${date}T11:00:00Z',
        if (note != null) 'visitNote': note,
        if (urgency != null) 'billingUrgency': urgency,
      });

  PendingVisitItemData pending(int id, int patientId, int? percent) =>
      PendingVisitItemData(
        visitId: id,
        patientId: patientId,
        patientName: '',
        patientImgUrl: '',
        primaryDiagnosis: '',
        visitTypeName: '',
        visitDate: '2026-11-05',
        timeFrom: '',
        timeTo: '',
        completionPercentage: percent,
      );

  testWidgets('list filters and calendar selection share real late visits',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <String>[];
    final openedPatients = <int>[];
    final openedForms = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 880,
          height: 560,
          child: LateDocumentationView(
            onOpenPatient: (v) => openedPatients.add(v.patientId),
            onOpenForm: (v) => openedForms.add(v.visitId),
            visits: [
              visit(11, 'Case One', '2026-11-05', 'Skilled Nursing',
                  patientId: 111, note: 'Gate code 1234', urgency: 'red'),
              visit(12, 'Case Two', '2026-11-05', 'Start of Care',
                  urgency: 'yellow'),
              visit(13, 'Earlier Case', '2026-10-15', 'Skilled Nursing'),
            ],
            patients: [
              AssignedPatientData(
                patientId: 111,
                dob: '1970-01-04',
                primaryDiagnosis: 'Recorded diagnosis',
                insurance: 'Medicare',
              ),
            ],
            loadPendingVisits: (day) async {
              requests.add(day);
              return PendingVisitsPopupData(
                date: day,
                visits: day == '2026-11-05'
                    ? [
                        pending(11, 111, 48),
                        pending(12, 99, 66),
                        pending(99, 99, 80)
                      ]
                    : [],
              );
            },
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('48%'), findsOneWidget);
    expect(find.text('66%'), findsNothing);
    expect(find.text('80%'), findsNothing);
    expect(find.text('Recorded diagnosis'), findsOneWidget);
    expect(find.textContaining('01/04/1970'), findsOneWidget);
    expect(find.text('Medicare'), findsOneWidget);
    expect(requests.where((day) => day == '2026-11-05'), hasLength(1));
    // The patient cell opens the chart, not the note.
    await tester.tap(find.text('Case One'));
    await tester.pumpAndSettle();
    expect(openedPatients, [111]);
    expect(openedForms, isEmpty);
    // Anywhere else on the row opens the visit note; nothing flips. Rows are
    // coloured by the billing deadline (red, yellow), not by having a note.
    await tester.tap(find.text('Medicare'));
    await tester.pumpAndSettle();
    expect(openedForms, [11]);
    expect(openedPatients, [111]);
    expect(find.text('Note :'), findsNothing);
    expect(find.text('Gate code 1234'), findsNothing);
    expect(find.text('Case One'), findsOneWidget);
    final urgencies =
        tester.widgetList<EmrDocRow>(find.byType(EmrDocRow)).map((r) => r.urgency);
    expect(urgencies.where((u) => u == BillingUrgency.red), hasLength(1));
    expect(urgencies.where((u) => u == BillingUrgency.yellow), hasLength(1));
    expect(emrBillingFill(BillingUrgency.red), kEmrNoteRowFill);
    expect(emrBillingFill(BillingUrgency.yellow), kEmrBillingSoonFill);
    expect(emrBillingFill(null), Colors.transparent);

    await tester.enterText(find.byType(TextField), 'CASE 1011');
    await tester.pumpAndSettle();
    expect(find.text('Case One').hitTestable(), findsOneWidget);
    expect(find.text('Case Two').hitTestable(), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter late documentation'));
    await tester.pumpAndSettle();
    Finder inPanel(String text) => find.descendant(
        of: find.byType(DocFilterPanel), matching: find.text(text));
    expect(inPanel('Filters'), findsOneWidget);
    expect(inPanel('Form Name'), findsOneWidget);
    await tester.tap(inPanel('Insurance'));
    await tester.pumpAndSettle();
    await tester.tap(inPanel('Medicare'));
    await tester.pumpAndSettle();
    expect(inPanel('Insurance (1)'), findsOneWidget);
    await tester.tap(find.byTooltip('Close filters'));
    await tester.pumpAndSettle();
    expect(find.byType(DocFilterPanel), findsNothing);
    expect(find.text('Case One').hitTestable(), findsOneWidget);
    expect(find.text('Case Two').hitTestable(), findsNothing);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Late Visits 1').hitTestable(), findsOneWidget);
    expect(find.text('Case One').hitTestable(), findsOneWidget);
    expect(find.text('Case Two').hitTestable(), findsNothing);
    // Calendar tile: the patient opens the chart; the space beside it
    // opens the visit note (no flip).
    await tester.tap(find.text('Case One').hitTestable());
    await tester.pumpAndSettle();
    expect(openedPatients, [111, 111]);
    await tester.tapAt(_besideName(tester, 'Case One'));
    await tester.pumpAndSettle();
    expect(openedForms, [11, 11]);
    expect(find.text('Gate code 1234'), findsNothing);
    expect(find.text('Case One').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('No late visits on this date.'), findsOneWidget);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('late-day-2026-11-06')));
    await tester.pumpAndSettle();
    expect(find.text('11/06/2026'), findsOneWidget);
    expect(find.text('No late visits on this date.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('late-day-2026-11-05')));
    await tester.pumpAndSettle();
    expect(find.text('48%').hitTestable(), findsOneWidget);
    expect(requests.where((day) => day == '2026-11-05'), hasLength(1));

    await tester.tap(find.text('November 2026'));
    await tester.pumpAndSettle();
    final datePicker = find.byType(CalendarDatePicker);
    expect(datePicker, findsOneWidget);
    await tester.tap(find.descendant(of: datePicker, matching: find.text('7')));
    await tester.pumpAndSettle();
    expect(find.text('11/07/2026'), findsOneWidget);
    expect(find.text('No late visits on this date.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all visits for the selected date can be scrolled into view',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final openedForms = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 880,
          height: 490,
          child: LateDocumentationView(
            onOpenForm: (v) => openedForms.add(v.visitId),
            visits: [
              for (var index = 1; index <= 18; index++)
                visit(
                    index, 'Day case $index', '2026-11-05', 'Skilled Nursing'),
              visit(19, 'Other day case', '2026-11-04', 'Skilled Nursing'),
            ],
            patients: const [],
            loadPendingVisits: (_) async => null,
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();

    final visitList = find.byKey(const ValueKey('late-selected-date-visits'));
    expect(find.text('Late Visits 18').hitTestable(), findsOneWidget);
    expect(find.text('Day case 18').hitTestable(), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Day case 18'),
      180,
      scrollable:
          find.descendant(of: visitList, matching: find.byType(Scrollable)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Day case 18').hitTestable(), findsOneWidget);
    expect(find.text('Other day case').hitTestable(), findsNothing);
    // Calendar tiles: anywhere beside the patient opens the visit note.
    await tester.tapAt(_besideName(tester, 'Day case 18'));
    await tester.pumpAndSettle();
    expect(openedForms, [18]);
    expect(find.text('Note :'), findsNothing);
    expect(find.text('No Note here'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('hovering a late day shows its visits by type, like Today\'s',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 880,
          height: 560,
          child: LateDocumentationView(
            visits: [
              visit(21, 'Soc Case', '2026-11-05', 'Start of Care'),
              visit(22, 'Nurse Case', '2026-11-05', 'Skilled Nursing'),
              visit(23, 'Other Nurse', '2026-11-05', 'Skilled Nursing'),
            ],
            patients: const [],
            loadPendingVisits: (day) async =>
                PendingVisitsPopupData(date: day, visits: []),
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Late Visits 3').hitTestable(), findsOneWidget);
    expect(find.text('1 SOC Visits'), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester
        .getCenter(find.byKey(const ValueKey('late-day-2026-11-05'))));
    await tester.pumpAndSettle();
    expect(find.text('1 SOC Visits'), findsOneWidget);
    expect(find.text('2 Late Visits'), findsOneWidget);
    expect(find.text('Late Visits 3'), findsNothing);

    // Leaving the day flips it back to the count.
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('1 SOC Visits'), findsNothing);
    expect(find.text('Late Visits 3').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
