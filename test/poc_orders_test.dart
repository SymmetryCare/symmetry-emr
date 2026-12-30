@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/plan_of_care.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_order_section_dialog.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// A backend with the Plan of Care orders.
class FakeOrders {
  List<PocChange> needs = [];
  Map<(String, String), PocItemOrder> ordered = {};
  bool supported = true;
  bool statusFails = false;
  Object? writeFails;
  PendingPhysicianOrder? pending;
  final created = <(List<int>, int?)>[];
  final written = <(int, String)>[];
  final opened = <int>[];

  late final api = PocOrderApi(
    loadStatus: () async {
      if (statusFails) throw const PocApiError('Request failed (500).', 500);
      return supported ? PocOrderStatus(needsOrder: List.of(needs), ordered: Map.of(ordered)) : null;
    },
    findPending: () async => pending,
    create: (ids, combineWith) async {
      created.add((ids, combineWith));
      needs = [for (final c in needs) if (!ids.contains(c.changeId)) c];
      return combineWith ?? 900;
    },
    write: (form, section) async {
      if (writeFails != null) throw writeFails!;
      written.add((form, section));
      needs = [for (final c in needs) if (c.section != section) c];
      return 'note of $section';
    },
    openOrder: (id) async => opened.add(id),
  );
}

const fall = PocChange(changeId: 1, section: 'safety-measures', itemKey: '10', text: 'Fall precautions');
const walker =
    PocChange(changeId: 2, section: 'dme-supplies', itemKey: '20', text: 'Walker', kind: 'removed');

void main() {
  Future<PocOrderController> pumpBar(WidgetTester tester, FakeOrders b) async {
    final orders = PocOrderController(b.api);
    addTearDown(orders.dispose);
    await orders.load();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PocOrderScope(
          controller: orders,
          child: const Column(children: [
            PocOrderBar(),
            PocOrderLine(section: 'safety-measures', itemKey: '10'),
            PocOrderLine(section: 'safety-measures', itemKey: '11'),
          ]),
        ),
      ),
    ));
    return orders;
  }

  testWidgets('one order for changes of several sections, all ticked', (tester) async {
    final b = FakeOrders()..needs = [fall, walker];
    await pumpBar(tester, b);
    expect(find.text('2 changes need a Physician Order'), findsOneWidget);
    expect(find.text('*Needs Order'), findsOneWidget);
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    expect(b.created.single.$1, [1, 2]);
    expect(b.created.single.$2, isNull);
    expect(b.opened, [900]);
    expect(find.byKey(const Key('poc-order-bar')), findsNothing);
  });

  testWidgets('an unticked change is left for another order', (tester) async {
    final b = FakeOrders()..needs = [fall, walker];
    await pumpBar(tester, b);
    await tester.tap(find.byKey(const Key('poc-change-2')));
    await tester.pump();
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    expect(b.created.single.$1, [1]);
    expect(find.text('1 change needs a Physician Order'), findsOneWidget);
    // Nothing ticked: says so at once, and makes no order.
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    expect(b.created, hasLength(1));
    expect(find.text('Tick the changes to order.'), findsOneWidget);
  });

  testWidgets('with a pending order from today, Combine writes in it', (tester) async {
    final b = FakeOrders()
      ..needs = [fall]
      ..pending = const PendingPhysicianOrder(patientFormId: 77, date: '2026-12-30', sameDay: true);
    await pumpBar(tester, b);
    await tester.tap(find.text('Create Order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Combine'));
    await tester.pumpAndSettle();
    expect(b.created.single.$2, 77);
    expect(b.opened, [77]);
  });

  testWidgets('an ordered item shows its date and opens its order', (tester) async {
    final b = FakeOrders()
      ..ordered = {
        ('safety-measures', '10'): PocItemOrder(patientFormId: 5521, createdAt: DateTime(2026, 12, 21)),
        ('safety-measures', '11'): PocItemOrder(createdAt: DateTime(2026, 12, 1)),
      };
    final orders = await pumpBar(tester, b);
    expect(find.text('Order created 12/21/2026'), findsOneWidget);
    expect(find.text('Order created 12/01/2026'), findsOneWidget);
    // The one of the plan of care itself has no order to view.
    expect(find.text('View Order'), findsOneWidget);
    await tester.tap(find.text('View Order'));
    await tester.pumpAndSettle();
    expect(b.opened, [5521]);
    expect(orders.revision, 1, reason: 'the sections load again after the order');
  });

  testWidgets('a backend without it shows nothing; a failed check can be retried', (tester) async {
    final b = FakeOrders()
      ..needs = [fall]
      ..supported = false;
    final orders = await pumpBar(tester, b);
    expect(find.byKey(const Key('poc-order-bar')), findsNothing);
    expect(find.text('*Needs Order'), findsNothing);
    expect(find.textContaining('Could not check'), findsNothing);

    b
      ..supported = true
      ..statusFails = true;
    await orders.load();
    await tester.pump();
    b.statusFails = false;
    await tester.tap(find.textContaining('Could not check'));
    await tester.pump();
    expect(find.text('1 change needs a Physician Order'), findsOneWidget);
  });

  group('from a Physician Order', () {
    Future<List<String>> pumpDialog(WidgetTester tester, FakeOrders b) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final notes = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: PocOrderSectionDialog(
          ptId: 5,
          section: 'safety-measures',
          patientFormId: 42,
          api: b.api,
          onOrderNote: notes.add,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                b.needs = [...b.needs, fall];
                PocOrderScope.read(context)!.saved('safety-measures');
              },
              child: const Text('Save a change'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return notes;
    }

    testWidgets('a saved change is written in that order, never a new one', (tester) async {
      final b = FakeOrders()..needs = [walker];
      final notes = await pumpDialog(tester, b);
      expect(find.text('Safety Measures'), findsOneWidget);
      expect(find.byKey(const Key('poc-order-bar')), findsNothing,
          reason: 'the change of another section is not for this dialog');
      await tester.tap(find.text('Save a change'));
      await tester.pumpAndSettle();
      expect(b.written, [(42, 'safety-measures')]);
      expect(notes, ['note of safety-measures']);
      expect(b.created, isEmpty);
      expect(find.byKey(const Key('poc-order-bar')), findsNothing);
    });

    testWidgets('says when it was not written in the order, and tries again', (tester) async {
      final b = FakeOrders()..writeFails = const PocApiError('Request failed (500).', 500);
      final notes = await pumpDialog(tester, b);
      await tester.tap(find.text('Save a change'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not written in this order. Request failed (500).'), findsOneWidget);
      expect(notes, isEmpty);
      b.writeFails = null;
      await tester.tap(find.text('Add to This Order'));
      await tester.pumpAndSettle();
      expect(notes, ['note of safety-measures']);
      expect(find.byKey(const Key('poc-order-bar')), findsNothing);
    });

    test('every section has its screen', () {
      for (final key in kPocOrderSections.keys) {
        expect(pocSectionWidget(key), isNot(isA<SizedBox>()), reason: key);
      }
    });
  });

  group('the Plan of Care page', () {
    Future<EMRNavigationController> pumpPage(WidgetTester tester, FakeOrders b) async {
      tester.view.physicalSize = const Size(1500, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // The test font is wider than Fira Sans: "View Current POC" overflows.
      final onError = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.exceptionAsString().contains('overflowed')) onError?.call(d);
      };
      addTearDown(() => FlutterError.onError = onError);
      final nav = EMRNavigationController();
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: nav,
        child: MaterialApp(home: Scaffold(body: PlanOfCareScreen(ptId: 5, orderApi: b.api))),
      ));
      await tester.pump(const Duration(seconds: 1));
      return nav;
    }

    PocOrderController ordersOf(WidgetTester tester) =>
        tester.widget<PocOrderScope>(find.byType(PocOrderScope)).notifier!;

    testWidgets('marks each section with a change that needs an order', (tester) async {
      await pumpPage(tester, FakeOrders()..needs = [fall, walker]);
      expect(find.byTooltip('Needs Order'), findsNWidgets(2));
      expect(find.text('2 changes need a Physician Order'), findsOneWidget);
    });

    testWidgets('Back asks for the order of a change made here, not of an older one',
        (tester) async {
      final b = FakeOrders()..needs = [walker];
      await pumpPage(tester, b);
      await tester.tap(find.text('Back'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Physician Order needed'), findsNothing);

      b.needs = [walker, fall];
      await ordersOf(tester).load();
      await tester.pump();
      await tester.tap(find.text('Back'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Physician Order needed'), findsOneWidget);
      expect(find.textContaining('1 Plan of Care change made here needs'), findsOneWidget);
      await tester.tap(find.text('Stay Here'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Physician Order needed'), findsNothing);
      expect(b.created, isEmpty);
    });
  });
}
