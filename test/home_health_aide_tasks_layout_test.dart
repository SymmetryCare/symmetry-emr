import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/home_health_aide_care_plan/static_widgets/care_plan_task_table.dart';

void main() {
  testWidgets('Narrow Tasks viewport keeps its columns laid out on navigation',
      (tester) async {
    final showTasks = ValueNotifier(false);
    final frequency = TextEditingController(text: 'Daily');
    addTearDown(showTasks.dispose);
    addTearDown(frequency.dispose);

    const frequencyKey = ValueKey('frequency');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 370,
            child: ValueListenableBuilder(
              valueListenable: showTasks,
              builder: (context, active, _) => ListView(
                children: [
                  if (active)
                    CarePlanTaskTable(
                      child: Row(
                        children: [
                          const Expanded(child: Text('Temperature')),
                          const Expanded(child: Text('Assigned')),
                          Expanded(
                            child: TextField(
                              key: frequencyKey,
                              controller: frequency,
                            ),
                          ),
                          const Expanded(child: Text('Notes')),
                        ],
                      ),
                    )
                  else
                    const Text('Pertinent Information'),
                ],
              ),
            ),
          ),
        ),
      ),
    ));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 30));
    addTearDown(mouse.removePointer);
    showTasks.value = true;
    await tester.pumpAndSettle();
    await mouse.moveTo(const Offset(420, 30));

    final card = find.byType(CarePlanTaskTable);
    final field = find.byKey(frequencyKey);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(card).width, 370);
    expect(tester.getSize(field).width, 125);
    expect(find.text('Daily'), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(Scrollbar)),
      findsOneWidget,
    );

    showTasks.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Pertinent Information'), findsOneWidget);
    showTasks.value = true;
    await tester.pumpAndSettle();
    await mouse.moveTo(const Offset(430, 30));
    expect(tester.takeException(), isNull);
    expect(find.text('Daily'), findsOneWidget);
  });
}
