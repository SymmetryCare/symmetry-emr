import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

/// Add Medications can be cancelled at any time without an order, after a
/// warning; nothing is written to the patient before Create Order.
PocMedicationData med(int id, String name, {String pocStatus = 'existing', String status = 'active'}) =>
    PocMedicationData(
        id: id, name: name, dose: '1 tablet', frequency: 'Daily', route: '', indication: 'Pain',
        specialInstructions: '', startDate: '2026-11-02', pocStatus: pocStatus, isHighRisk: false,
        isPrn: false, status: status);

class FakeWrites extends MedicationWrites {
  final calls = <String>[];
  Object? orderError;
  List<PocMedicationData> server;
  FakeWrites(this.server);

  @override
  Future<int?> create(BuildContext context, Map<String, dynamic> body) async {
    calls.add('create ${body['name']} ${body['pocStatus']}');
    server = [...server, med(50, '${body['name']}', pocStatus: '${body['pocStatus']}')];
    return 50;
  }

  @override
  Future<void> update(BuildContext context, int id, Map<String, dynamic> body) async {
    calls.add('update $id ${body['frequency']} ${body['indication']}');
    server = [
      for (final m in server) m.id == id ? med(id, m.name, pocStatus: 'changed') : m,
    ];
  }

  @override
  Future<PocMedicationData?> discontinue(BuildContext context, int id, String date) async {
    calls.add('discontinue $id $date');
    return null;
  }

  @override
  Future<int> order(BuildContext context,
      {required int ptId, required List<int> medicationIds, int? combineWith}) async {
    calls.add('order $medicationIds');
    if (orderError != null) throw orderError!;
    return 9;
  }
}

void main() {
  late FakeWrites writes;
  bool? result;
  var closed = false;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, {bool fromOrder = false}) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) onError?.call(d);
    };
    addTearDown(() => FlutterError.onError = onError);
    writes = FakeWrites([med(1, 'Aspirin'), med(2, 'Baclofen')]);
    closed = false;
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<bool>(
                context: context,
                builder: (_) => AddMedicationPopup(
                  ptId: 1,
                  fromOrder: fromOrder,
                  writes: writes,
                  searchDrugs: (_) async => const [],
                  loadDoseTypes: () async => kDoseTypes,
                  findPendingOrder: () async => null,
                  loadCurrent: () async => (PocMedicationList(writes.server, ''), <dynamic>[]),
                ),
              );
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await settle(tester);
  }

  Future<void> pickFrequency(WidgetTester tester, String current, String next) async {
    await tap(tester, find.widgetWithText(TextField, current));
    await tap(tester, find.widgetWithText(PopupMenuItem<String>, next));
  }

  /// Aspirin: Daily -> Weekly, Save.
  Future<void> changeAspirin(WidgetTester tester) async {
    await tap(tester, find.byKey(const Key('med-open-1')));
    await pickFrequency(tester, 'Daily', 'Weekly');
    await tap(tester, find.text('Save'));
  }

  testWidgets('nothing done: Cancel closes with no warning', (tester) async {
    await open(tester);
    await tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
    expect(result, isFalse);
  });

  testWidgets('a medication that already needed an order does not stop Cancel', (tester) async {
    await open(tester);
    expect(find.text('*Needs Order'), findsNWidgets(2));
    await tap(tester, find.byIcon(Icons.close));
    expect(closed, isTrue);
  });

  testWidgets('a saved change is not written; Cancel warns, Stay keeps it, Leave drops it',
      (tester) async {
    await open(tester);
    await changeAspirin(tester);
    expect(writes.calls, isEmpty);
    expect(find.text('*Needs Order (not saved yet)'), findsOneWidget);

    await tap(tester, find.text('Cancel'));
    expect(find.text('Leave without saving?'), findsOneWidget);
    expect(find.textContaining('Aspirin (changed)'), findsOneWidget);
    await tap(tester, find.text('Stay'));
    expect(closed, isFalse);
    expect(find.text('*Needs Order (not saved yet)'), findsOneWidget);

    await tap(tester, find.text('Cancel'));
    await tap(tester, find.text('Leave'));
    expect(closed, isTrue);
    expect(result, isFalse);
    expect(writes.calls, isEmpty);
  });

  testWidgets('X and a click outside warn too', (tester) async {
    await open(tester);
    await changeAspirin(tester);
    await tap(tester, find.byIcon(Icons.close));
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tap(tester, find.text('Stay'));
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    expect(find.text('Leave without saving?'), findsOneWidget);
    expect(closed, isFalse);
  });

  testWidgets('typed but not saved: warns', (tester) async {
    for (final fromOrder in [false, true]) {
      await open(tester, fromOrder: fromOrder);
      await tester.enterText(find.widgetWithText(TextField, 'e.g. 1'), '2');
      await tap(tester, find.text('Cancel'));
      expect(find.textContaining('information you entered will be lost'), findsOneWidget);
      await tap(tester, find.text('Leave'));
      expect(closed, isTrue);
    }
  });

  testWidgets('Create Order writes the change, then orders it; then Cancel just closes',
      (tester) async {
    await open(tester);
    await changeAspirin(tester);
    await tap(tester, find.text('Create Order'));
    expect(writes.calls, ['update 1 Weekly Pain', 'order [1]']);
    await tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
    expect(result, isTrue);
  });

  testWidgets('a second change is added to the first', (tester) async {
    await open(tester);
    await changeAspirin(tester);
    await tap(tester, find.byKey(const Key('med-open-1')));
    await tester.enterText(find.widgetWithText(TextField, 'Pain'), 'Fever');
    await tap(tester, find.text('Save'));
    expect(writes.calls, isEmpty);
    await tap(tester, find.text('Create Order'));
    expect(writes.calls, ['update 1 Weekly Fever', 'order [1]']);
  });

  testWidgets('a new medication and a discontinued one wait for the order', (tester) async {
    await open(tester);
    await tap(tester, find.byType(Radio<MedicationStatusType>).at(1));
    await tester.enterText(
        find.widgetWithText(TextField, 'type medication and select from list'), 'Zinc');
    await tap(tester, find.widgetWithText(TextField, 'mm/dd/yyyy').first);
    await tap(tester, find.text('OK'));
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 1'), 'as directed');
    await pickFrequency(tester, 'select frequency', 'Daily');
    await tester.enterText(find.widgetWithText(TextField, 'enter text').first, 'Cold');
    await tap(tester, find.text('Save'));
    expect(find.text('Zinc as directed'), findsOneWidget);

    // Discontinue Baclofen: tick only it.
    await tap(tester, find.byKey(const Key('med-open-2')));
    await tap(tester, find.byType(Radio<MedicationStatusType>).at(3));
    await tap(tester, find.widgetWithText(TextField, 'mm/dd/yyyy').last);
    await tap(tester, find.text('OK'));
    await tap(tester, find.text('Save'));
    expect(writes.calls, isEmpty);

    await tap(tester, find.text('Cancel'));
    expect(find.textContaining('Baclofen (discontinued)'), findsOneWidget);
    expect(find.textContaining('Zinc (new)'), findsOneWidget);
    await tap(tester, find.text('Stay'));

    await tap(tester, find.text('Create Order'));
    expect(writes.calls.first, startsWith('discontinue 2 '));
    expect(writes.calls.skip(1), ['create Zinc new', 'order [2, 50]']);
  });

  testWidgets('an Existing medication is saved at once, as before', (tester) async {
    await open(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'type medication and select from list'), 'Zinc');
    await tap(tester, find.widgetWithText(TextField, 'mm/dd/yyyy').first);
    await tap(tester, find.text('OK'));
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 1'), 'as directed');
    await pickFrequency(tester, 'select frequency', 'Daily');
    await tester.enterText(find.widgetWithText(TextField, 'enter text').first, 'Cold');
    await tap(tester, find.text('Save'));
    expect(writes.calls, ['create Zinc existing']);
    await tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
    expect(result, isTrue);
  });

  testWidgets('Undo takes one change back', (tester) async {
    await open(tester);
    await changeAspirin(tester);
    await tap(tester, find.byKey(const Key('med-undo-1')));
    expect(find.text('*Needs Order (not saved yet)'), findsNothing);
    await tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
  });

  testWidgets('the order fails after saving: says so, and can be tried again', (tester) async {
    await open(tester);
    await changeAspirin(tester);
    writes.orderError = 'Server error';
    await tap(tester, find.text('Create Order'));
    expect(find.text('Server error'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(find.textContaining('Aspirin is already saved and still needs an order.'), findsOneWidget);
    await tap(tester, find.text('Stay'));
    writes.orderError = null;
    await tap(tester, find.text('Create Order'));
    // Saved once only.
    expect(writes.calls, ['update 1 Weekly Pain', 'order [1]', 'order [1]']);
    await tap(tester, find.text('Cancel'));
    expect(closed, isTrue);
  });

  testWidgets('a narrow window keeps the popup open while it holds a change', (tester) async {
    await open(tester);
    await changeAspirin(tester);
    tester.view.physicalSize = const Size(700, 1000);
    await settle(tester);
    expect(closed, isFalse);
    expect(find.byType(AddMedicationPopup), findsOneWidget);
  });
}
