import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_column_sort.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_documentation_view.dart';

void main() {
  group('EmrColumnSort', () {
    test('a click cycles ascending, descending, off', () {
      var sort = EmrColumnSort.next(null, 2);
      expect(sort, const EmrColumnSort(2));
      sort = EmrColumnSort.next(sort, 2);
      expect(sort, const EmrColumnSort(2, ascending: false));
      expect(EmrColumnSort.next(sort, 2), isNull);
      // Another column starts again at ascending.
      expect(EmrColumnSort.next(sort, 3), const EmrColumnSort(3));
    });

    test('sorts by date, blanks last both ways, ties keep their order', () {
      final rows = [
        ('b', DateTime(2026, 12, 3)),
        ('none', null),
        ('a', DateTime(2026, 12, 1)),
        ('b2', DateTime(2026, 12, 3)),
        ('c', DateTime(2026, 12, 9)),
      ];
      List<String> names(EmrColumnSort sort) =>
          [for (final row in sort.apply(rows, (r) => r.$2)) row.$1];
      expect(names(const EmrColumnSort(0)), ['a', 'b', 'b2', 'c', 'none']);
      expect(names(const EmrColumnSort(0, ascending: false)),
          ['c', 'b', 'b2', 'a', 'none']);
    });

    test('sorts text without case and numbers, blanks last', () {
      final text = ['beta', '', 'Alpha', 'gamma', '—'];
      expect(const EmrColumnSort(0).apply(text, (t) => t),
          ['Alpha', 'beta', 'gamma', '', '—']);
      expect(const EmrColumnSort(0, ascending: false).apply(text, (t) => t),
          ['gamma', 'beta', 'Alpha', '', '—']);
      final numbers = <int?>[40, null, 5, 100];
      expect(const EmrColumnSort(0).apply(numbers, (n) => n),
          [5, 40, 100, null]);
      expect(const EmrColumnSort(0, ascending: false).apply(numbers, (n) => n),
          [100, 40, 5, null]);
    });
  });

  testWidgets('Late Documentation Form Date heading sorts up, down, off',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SummaryVisit visit(int id, String name, String date) =>
        SummaryVisit.fromJson({
          'visitId': id,
          'patientId': id,
          'patientName': name,
          'mrn': id + 1000,
          'visitType': 'Skilled Nursing',
          'visitDateTimeFrom': '${date}T17:00:00Z',
          'visitDateTimeTo': '${date}T18:00:00Z',
        });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 880,
          height: 560,
          child: LateDocumentationView(
            visits: [
              visit(1, 'Middle Case', '2026-11-10'),
              visit(2, 'Newest Case', '2026-11-20'),
              visit(3, 'Oldest Case', '2026-11-01'),
            ],
            patients: const [],
            loadPendingVisits: (_) async => PendingVisitsPopupData(date: '', visits: const []),
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    Color? arrowColor(IconData icon) =>
        tester.widget<Icon>(find.byIcon(icon)).color;

    List<String> order() {
      final names = ['Middle Case', 'Newest Case', 'Oldest Case'];
      names.sort((a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b).first).dy));
      return names;
    }

    expect(order(), ['Middle Case', 'Newest Case', 'Oldest Case']);
    expect(find.byIcon(Icons.arrow_drop_up), findsNothing);
    expect(find.byIcon(Icons.arrow_drop_down), findsNothing);

    await tester.tap(find.text('Form Date'));
    await tester.pumpAndSettle();
    expect(order(), ['Oldest Case', 'Middle Case', 'Newest Case']);
    expect(arrowColor(Icons.arrow_drop_up), EmrSortableHeading.activeColor);
    expect(arrowColor(Icons.arrow_drop_down), EmrSortableHeading.idleColor);

    await tester.tap(find.text('Form Date'));
    await tester.pumpAndSettle();
    expect(order(), ['Newest Case', 'Middle Case', 'Oldest Case']);
    expect(arrowColor(Icons.arrow_drop_up), EmrSortableHeading.idleColor);
    expect(arrowColor(Icons.arrow_drop_down), EmrSortableHeading.activeColor);

    await tester.tap(find.text('Form Date'));
    await tester.pumpAndSettle();
    expect(order(), ['Middle Case', 'Newest Case', 'Oldest Case']);
    expect(find.byIcon(Icons.arrow_drop_up), findsNothing);
    expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
  });

  testWidgets('Late Documentation Patient Name and % Complete headings sort',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SummaryVisit visit(int id, String name, int percent) =>
        SummaryVisit.fromJson({
          'visitId': id,
          'patientId': id,
          'patientName': name,
          'mrn': id + 1000,
          'visitType': 'Skilled Nursing',
          'visitDateTimeFrom': '2026-11-10T17:00:00Z',
          'visitDateTimeTo': '2026-11-10T18:00:00Z',
          'completionPercentage': percent,
        });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 880,
          height: 560,
          child: LateDocumentationView(
            visits: [
              visit(1, 'Carol', 10),
              visit(2, 'alice', 90),
              visit(3, 'Bob', 50),
            ],
            patients: const [],
            loadPendingVisits: (_) async =>
                PendingVisitsPopupData(date: '', visits: const []),
            dueLabel: (_) => null,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    List<String> order() {
      final names = ['Carol', 'alice', 'Bob'];
      names.sort((a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy));
      return names;
    }

    await tester.tap(find.text('Patient Name'));
    await tester.pumpAndSettle();
    expect(order(), ['alice', 'Bob', 'Carol']);
    await tester.tap(find.text('Patient Name'));
    await tester.pumpAndSettle();
    expect(order(), ['Carol', 'Bob', 'alice']);

    // Another heading starts its own ascending sort.
    await tester.tap(find.text('% Complete'));
    await tester.pumpAndSettle();
    expect(order(), ['Carol', 'Bob', 'alice']);
    await tester.tap(find.text('% Complete'));
    await tester.pumpAndSettle();
    expect(order(), ['alice', 'Bob', 'Carol']);
  });
}
