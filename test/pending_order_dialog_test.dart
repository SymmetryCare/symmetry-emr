import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/pending_order_dialog.dart';

/// Physician Order 5.3: Create Order with a pending order (Combine or Create
/// new order), and deleting an order takes back what it added.
void main() {
  test('asks with the US date of the pending order', () {
    expect(pendingOrderQuestion('2026-12-11'),
        'You already have a pending physician order dated 12/11/2026. Combine with that order or create a new order?');
    expect(pendingOrderUsDate('not a date'), 'not a date');
  });

  testWidgets("Combine for today's order", (tester) async {
    PendingOrderChoice? picked;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await askPendingOrder(context, date: '2026-12-19', sameDay: true),
          child: const Text('Create Order'),
        ),
      ),
    ));
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('dated 12/19/2026'), findsOneWidget);
    expect(find.text(kOtherDayOrderNote), findsNothing);
    await tester.tap(find.text('Combine'));
    await tester.pumpAndSettle();
    expect(picked, PendingOrderChoice.combine);
  });

  testWidgets('an order from another day stays separate: Combine is off', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PendingOrderDialog(date: '2026-12-11', sameDay: false))));
    expect(find.textContaining('dated 12/11/2026'), findsOneWidget);
    expect(find.text(kOtherDayOrderNote), findsOneWidget);
    final combine = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Combine'));
    expect(combine.onPressed, isNull);
  });

  testWidgets('Create new order and Close', (tester) async {
    PendingOrderChoice? picked = PendingOrderChoice.combine;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await askPendingOrder(context, date: '2026-12-11', sameDay: false),
          child: const Text('Create Order'),
        ),
      ),
    ));
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create new order'));
    await tester.pumpAndSettle();
    expect(picked, PendingOrderChoice.createNew);

    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });

  test('after deleting an order, says what it took back', () {
    expect(orderDeletedMessage({}), 'Physician Order deleted.');
    expect(orderDeletedMessage({'medications': 2, 'allergies': 1, 'diagnoses': 0, 'interventions': 1}),
        'Physician Order deleted, with what it added or changed: 2 medications, 1 allergy, 1 intervention.');
  });
}
