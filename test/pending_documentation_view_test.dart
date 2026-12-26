import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/doc_filter_panel.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_documentation_view.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

void main() {
  testWidgets('the pending layout preserves the existing popup bounds',
      (tester) async {
    tester.view.physicalSize = const Size(1536, 824);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<Rect> popupBounds({Widget? expandedBody}) async {
      await tester.pumpWidget(MaterialApp(
        home: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 200),
          child: DialogueTemplateNoButtons(
            width: double.infinity,
            height: double.infinity,
            title: "Today's Documentation",
            expandedBody: expandedBody,
            body: const [SizedBox(height: 584)],
          ),
        ),
      ));
      return tester.getRect(find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).borderRadius ==
                BorderRadius.circular(8),
      ));
    }

    final original = await popupBounds();
    expect(await popupBounds(expandedBody: const SizedBox.expand()), original);
  });

  testWidgets(
      'pending documentation shares filters and opens visits from both tabs',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SummaryVisit visit(int id, String name, String day, String form) =>
        SummaryVisit.fromJson({
          'visitId': id,
          'patientId': id,
          'patientName': name,
          'mrn': 1000 + id,
          'visitType': form,
          'visitDateTimeFrom': '${day}T09:00:00Z',
          'visitDateTimeTo': '${day}T11:00:00Z',
          if (id == 1) 'completionPercentage': 37.0,
        });

    final requestedDates = <String>[];
    final openedPatients = <int>[];
    final openedForms = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 810,
          height: 555,
          child: LateDocumentationView.pending(
            onOpenPatient: (v) => openedPatients.add(v.patientId),
            onOpenForm: (v) => openedForms.add(v.visitId),
            visits: [
              visit(1, 'Patient One', '2026-11-05', 'Start of Care'),
              visit(2, 'Patient Two', '2026-10-16', 'Skilled Nursing'),
            ],
            patients: [
              AssignedPatientData(
                patientId: 1,
                dob: '1975-02-03',
                primaryDiagnosis: 'Recorded diagnosis',
                insurance: 'Medicare',
              ),
            ],
            loadPendingVisits: (date) async {
              requestedDates.add(date);
              return PendingVisitsPopupData(date: date, visits: []);
            },
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('MRN: 1001'), findsOneWidget);
    expect(find.textContaining('02/03/1975'), findsOneWidget);
    expect(find.text('Recorded diagnosis'), findsOneWidget);
    expect(find.text('37%'), findsOneWidget);
    expect(find.byTooltip('Completion unavailable'), findsOneWidget);
    // The patient cell opens the chart; the rest of the row opens the
    // visit note (no flip).
    await tester.tap(find.text('Patient One'));
    await tester.pumpAndSettle();
    expect(openedPatients, [1]);
    expect(openedForms, isEmpty);
    await tester.tap(find.text('Start of Care'));
    await tester.pumpAndSettle();
    expect(openedForms, [1]);
    expect(find.text('Note :'), findsNothing);
    expect(find.text('Patient One'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '1002');
    await tester.pumpAndSettle();
    expect(find.text('Patient One').hitTestable(), findsNothing);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter pending documentation'));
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
    expect(find.text('Patient Two').hitTestable(), findsNothing);

    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Pending Visits 1').hitTestable(), findsOneWidget);
    expect(find.text('SOC').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Patient One').hitTestable());
    await tester.pumpAndSettle();
    expect(openedPatients, [1, 1]);
    expect(find.text('Note :'), findsNothing);
    expect(find.text('Patient One').hitTestable(), findsOneWidget);
    expect(requestedDates.where((date) => date == '2026-11-05'), hasLength(1));

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('No pending visits on this date.'), findsOneWidget);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pending-day-2026-11-06')));
    await tester.pumpAndSettle();
    expect(find.text('11/06/2026'), findsOneWidget);

    await tester.tap(find.text('November 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(CalendarDatePicker),
      matching: find.text('5'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('37%').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('discharge forms without a visit are listed and open (task 2.5)',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The test font is wider than the app's: the calendar's cells overflow.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);
    SummaryVisit form(int id, String name) => SummaryVisit.fromJson({
          'visitId': null,
          'patientId': 1,
          'patientName': 'Patient One',
          'visitType': name,
          'patientFormId': id,
          'formDate': '2027-01-14T00:00:00Z',
          'completionPercentage': 0,
        });
    final opened = <int?>[];
    final requested = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 810,
          height: 555,
          child: LateDocumentationView.pending(
            visits: [
              form(91, 'OASIS RN Discharge (Non-Visit)'),
              form(92, 'Skilled Nursing Discharge Summary (Non-Visit)'),
            ],
            patients: const [],
            loadPendingVisits: (date) async {
              requested.add(date);
              return null;
            },
            dueLabel: (_) => null,
            onOpenForm: (v) => opened.add(v.patientFormId),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('01/14/2027'), findsNWidgets(2));
    await tester
        .tap(find.text('Skilled Nursing Discharge Summary (Non-Visit)'));
    await tester.pumpAndSettle();
    expect(opened, [92]);

    // The calendar puts them on that day, with no visit time.
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('No visit'), findsNWidgets(2));
    await tester.tap(find.text('No visit').first);
    await tester.pumpAndSettle();
    expect(opened, [92, 91]);
    expect(requested, isEmpty);
  });
}
