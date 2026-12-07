import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/reminder_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/order_supply_column_widgets.dart';

RemiderListData _todo(int id, String priority) => RemiderListData(
      reminderId: id,
      title: 'Task $id',
      clinicianName: '',
      date: '2026-12-07',
      startTime: '',
      endTime: '',
      priority: priority,
      isCompleted: false,
      createdAt: '',
    );

void main() {
  group('filterTodosByPriority', () {
    final todos = [_todo(1, 'High'), _todo(2, 'Medium'), _todo(3, 'low'), _todo(4, 'HIGH')];
    ids(List<RemiderListData> l) => [for (final t in l) t.reminderId];

    test('All keeps every reminder', () {
      expect(ids(filterTodosByPriority(todos, 'All')), [1, 2, 3, 4]);
    });

    test('a priority keeps only its reminders, whatever their case', () {
      expect(ids(filterTodosByPriority(todos, 'High')), [1, 4]);
      expect(ids(filterTodosByPriority(todos, 'Medium')), [2]);
      expect(ids(filterTodosByPriority(todos, 'Low')), [3]);
    });
  });

  testWidgets('picking a priority reports it and shows it in the box', (tester) async {
    String? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topRight,
          child: CustomDropdown(
            label: 'Priority:',
            items: const ['All', 'High', 'Medium', 'Low'],
            initialValue: 'All',
            onChanged: (v) => picked = v,
          ),
        ),
      ),
    ));
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();
    expect(picked, 'High');
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Medium'), findsNothing);
  });
}
