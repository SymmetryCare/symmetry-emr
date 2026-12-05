import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/reminder_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/order_supply_column_widgets.dart';

RemiderListData _todo(int id, String date) => RemiderListData(
      reminderId: id,
      title: 'Task $id',
      clinicianName: '',
      date: date,
      startTime: '',
      endTime: '',
      priority: 'High',
      isCompleted: false,
      createdAt: '',
    );

void main() {
  group('todoDays', () {
    test('day view is just the picked date, time dropped', () {
      expect(todoDays(DateTime(2026, 12, 5, 14, 30), week: false),
          [DateTime(2026, 12, 5)]);
    });

    test('week view is the picked date and the 6 after it', () {
      final days = todoDays(DateTime(2026, 12, 5), week: true);
      expect(days.length, 7);
      expect(days.first, DateTime(2026, 12, 5));
      expect(days.last, DateTime(2026, 12, 11));
    });

    test('week view crosses month and year ends', () {
      final days = todoDays(DateTime(2026, 12, 29), week: true);
      expect(days.last, DateTime(2027, 1, 4));
    });
  });

  group('todoRangeLabel', () {
    test('day', () {
      expect(todoRangeLabel(DateTime(2026, 12, 5), week: false), '12/05/2026');
    });
    test('week in one year', () {
      expect(todoRangeLabel(DateTime(2026, 12, 5), week: true),
          '12/05 – 12/11/2026');
    });
    test('week across a new year shows both years', () {
      expect(todoRangeLabel(DateTime(2026, 12, 29), week: true),
          '12/29/2026 – 01/04/2027');
    });
  });

  test('sortTodosByDate orders by day and keeps API order within a day', () {
    final sorted = sortTodosByDate([
      _todo(1, '2026-12-07'),
      _todo(2, '2026-12-05'),
      _todo(3, '2026-12-07'),
      _todo(4, '2026-12-05'),
    ]);
    expect(sorted.map((t) => t.reminderId), [2, 4, 1, 3]);
  });

  test('TodoDayHeading labels today and tomorrow', () {
    final now = DateTime(2026, 12, 5, 9);
    expect(TodoDayHeading.label('2026-12-05', now: now), 'Today · Sat, Dec 5');
    expect(TodoDayHeading.label('2026-12-06', now: now), 'Tomorrow · Sun, Dec 6');
    expect(TodoDayHeading.label('2026-12-08', now: now), 'Tue, Dec 8');
  });

  testWidgets('Priority dropdown shows its label before the value',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: CustomDropdown(
            label: 'Priority:',
            items: ['All', 'High', 'Medium', 'Low'],
          ),
        ),
      ),
    ));
    expect(find.text('Priority:'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    final labelX = tester.getTopLeft(find.text('Priority:')).dx;
    final valueX = tester.getTopLeft(find.text('All')).dx;
    expect(labelX, lessThan(valueX));
  });

  testWidgets('TodoRangeToggle reports Day and Week taps', (tester) async {
    bool? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: TodoRangeToggle(week: false, onChanged: (w) => picked = w),
        ),
      ),
    ));
    await tester.tap(find.text('Week'));
    expect(picked, isTrue);
    await tester.tap(find.text('Day'));
    expect(picked, isFalse);
  });
}
