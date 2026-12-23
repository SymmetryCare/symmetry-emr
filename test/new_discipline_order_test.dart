import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/add_discipline_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

const _eight = TimeOfDay(hour: 8, minute: 0);
const _nine = TimeOfDay(hour: 9, minute: 0);

/// Stands in for the API: a care team (PT, OT), the discipline list, an
/// episode from 12/07/2026 and three visits (two movable PT, a completed
/// OT). [addResults] answer add-with-visits in turn (then ok).
class _FakeSource implements NewDisciplineSource {
  _FakeSource({this.failSetup = false, List<AddWithVisitsResult>? addResults})
      : addResults = addResults ?? [];
  final bool failSetup;
  final List<AddWithVisitsResult> addResults;
  final moves = <({int id, DateTime date, int? reason})>[];
  final cancels = <({int id, int? reason})>[];
  final addCalls = <({List<String> added, List<DateTime> dates})>[];
  int setupCalls = 0;

  @override
  Future<NewDisciplineSetup> loadSetup(BuildContext context) async {
    setupCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (failSetup && setupCalls == 1) throw 'The care team could not be loaded.';
    return NewDisciplineSetup(
      patientId: 9,
      careTeam: const [
        ExistingDiscipline('PT', 'Marrie Thomas', '(2w4, 1w3)'),
        ExistingDiscipline('OT', '', ''),
      ],
      options: const [
        DisciplineOption(id: 1, code: 'SN', name: 'Skilled Nursing'),
        DisciplineOption(id: 2, code: 'PT', name: 'Physical Therapy'),
        DisciplineOption(id: 3, code: 'OT', name: 'Occupational Therapy'),
        DisciplineOption(id: 4, code: 'HHA', name: 'Home Health Aide'),
      ],
      episode: OrderEpisode(DateTime(2026, 12, 7), DateTime(2027, 2, 4)),
    );
  }

  @override
  Future<List<OrderVisit>> loadVisits(
          BuildContext context, NewDisciplineSetup setup) async =>
      [
        OrderVisit(id: 101, serverId: 101, date: DateTime(2026, 12, 10),
            start: _eight, end: _nine, discipline: 'PT', clinician: 'Marrie Thomas'),
        OrderVisit(id: 102, serverId: 102, date: DateTime(2026, 12, 8),
            start: _eight, end: _nine, discipline: 'OT', clinician: 'John Smith',
            locked: true, status: 'Completed'),
        OrderVisit(id: 103, serverId: 103, date: DateTime(2026, 12, 17),
            start: _eight, end: _nine, discipline: 'PT', clinician: 'Marrie Thomas'),
      ];

  @override
  Future<String?> moveVisit(BuildContext context, OrderVisit visit,
      {int? reasonId}) async {
    moves.add((id: visit.serverId!, date: visit.date, reason: reasonId));
    return null;
  }

  @override
  Future<List<MoveReason>> loadReasons(BuildContext context) async =>
      const [(id: 5, label: 'Patient request')];

  @override
  Future<ServerCallResult> cancelVisit(BuildContext context, OrderVisit visit,
      {int? reasonId}) async {
    cancels.add((id: visit.serverId!, reason: reasonId));
    return const ServerCallResult.ok();
  }

  @override
  Future<AddWithVisitsResult> addDisciplinesWithVisits(BuildContext context,
      NewDisciplineSetup setup, List<String> added, List<OrderVisit> planned) async {
    addCalls.add((added: List.of(added), dates: [for (final v in planned) v.date]));
    return addResults.isEmpty ? const AddWithVisitsResult.ok() : addResults.removeAt(0);
  }
}

/// Ticks the option, adds SN, submits and plans an SN visit on 12/09.
Future<void> _addSnAndPlan(WidgetTester tester) async {
  await tester.tap(find.text('Add a New Discipline'));
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ndDisciplineDropdown')));
  await _settle(tester);
  await tester.tap(find.text('SN - Skilled Nursing').last);
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ndAddDiscipline')));
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ndSubmit')));
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ndDay-2026-12-09')));
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  // The app bar animates, so no pumpAndSettle.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpCheckbox(
    WidgetTester tester, void Function(bool, String?) report) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  tester.view.physicalSize = const Size(1440, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('overflowed') || text.contains('google_fonts') ||
        text.contains('GoogleFonts') || text.contains('FiraSans')) {
      return;
    }
    onError?.call(details);
  };
  addTearDown(() => FlutterError.onError = onError);

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => FormBuilderProvider()),
      ChangeNotifierProvider(create: (_) => SideDrawerProvider()),
      ChangeNotifierProvider(create: (_) => EMRNavigationController()),
    ],
    child: ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, __) => MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Scaffold(
          body: DynamicCheckboxElement(
            label: 'Add a New Discipline',
            value: '',
            selected: false,
            index: 2,
            popupCode: 'TEXTFIELD',
            onTap: (v, _) => report(v, null),
            onPopupValueChange: (v) => report(true, v),
          ),
        ),
      ),
    ),
  ));
}

void main() {
  // The flow remembers each order (by form) for "View Disciplines".
  setUp(() => clearNewDisciplineOrder(0));

  group('rules', () {
    test('only "Add a New Discipline" opens the popup', () {
      expect(isAddNewDiscipline('Add a New Discipline'), isTrue);
      expect(isAddNewDiscipline('<b>Add a New Discipline</b> '), isTrue);
      expect(isAddNewDiscipline('Edit Frequencies'), isFalse);
    });

    test('dropdown leaves out the care team and what was added', () {
      const all = [
        DisciplineOption(id: 1, code: 'SN', name: ''),
        DisciplineOption(id: 2, code: 'PT', name: ''),
        DisciplineOption(id: 3, code: 'MSW', name: ''),
      ];
      expect(availableDisciplines(all, ['PT'], ['SN']).map((o) => o.code), ['MSW']);
    });

    test('frequency label drops the effective date', () {
      expect(frequencyLabel('PT', '2w2, 1w3 eff 4/2/2025'), '(PT 2W2, 1W3)');
      expect(frequencyLabel('PT', ''), '');
    });

    test('server dates: ISO and US', () {
      expect(parseServerDate('2025-04-29T00:00:00.000Z'), DateTime(2025, 4, 29));
      expect(parseServerDate('04/29/2025'), DateTime(2025, 4, 29));
      expect(parseServerDate('x'), isNull);
    });

    test('hex colours', () {
      expect(parseHexColor('#6c5ce7'), const Color(0xFF6C5CE7));
      expect(parseHexColor('nope'), isNull);
    });

    test('visits are numbered by day then start time', () {
      final d = DateTime(2026, 12, 1);
      final n = visitNumbers([
        OrderVisit(id: 1, date: DateTime(2026, 12, 2), start: _eight, end: _nine, discipline: 'PT'),
        OrderVisit(id: 2, date: d, start: const TimeOfDay(hour: 10, minute: 0), end: const TimeOfDay(hour: 11, minute: 0), discipline: 'OT'),
        OrderVisit(id: 3, date: d, start: _eight, end: _nine, discipline: 'SN'),
      ]);
      expect(n, {3: 1, 2: 2, 1: 3});
    });

    test('episode: server end, calendar runs Sunday to Saturday', () {
      final e = OrderEpisode(DateTime(2026, 3, 4), DateTime(2026, 5, 2));
      expect(e.dayNumber(DateTime(2026, 3, 4)), 1);
      expect(e.dayNumber(DateTime(2026, 5, 2)), 60);
      expect(e.dayNumber(DateTime(2026, 5, 3)), 0);
      final days = e.calendarDays();
      expect(days.first, DateTime(2026, 3, 1));
      expect(days.length % 7, 0);
      expect(days.last.weekday, DateTime.saturday);
    });

    test('a 404 for the route itself, not a missing record', () {
      expect(isMissingRoute(404, {'message': 'Cannot POST /discipline/patient/9/add-with-visits'}), isTrue);
      expect(isMissingRoute(404, {'message': 'Patient referral not found'}), isFalse);
      expect(isMissingRoute(400, {'message': 'Cannot POST /x'}), isFalse);
    });

    final setup = NewDisciplineSetup(
      patientId: 9,
      careTeam: const [],
      options: const [
        DisciplineOption(id: 11, code: 'SN', name: 'Skilled Nursing'),
        DisciplineOption(id: 14, code: 'HHA', name: 'Home Health Aide'),
      ],
      episode: OrderEpisode(DateTime(2026, 12, 7)),
    );
    final planned = [
      OrderVisit(id: -2, date: DateTime(2026, 12, 16), start: _eight, end: _nine, discipline: 'SN'),
      OrderVisit(id: -1, date: DateTime(2026, 12, 9), start: _eight, end: _nine, discipline: 'SN'),
      OrderVisit(id: -3, date: DateTime(2026, 12, 10), start: const TimeOfDay(hour: 13, minute: 30), end: const TimeOfDay(hour: 14, minute: 0), discipline: 'HHA'),
    ];

    test('add-with-visits body: ids, wire times, visits by date', () {
      final r = addWithVisitsRequest(
          patientFormId: 77, setup: setup, added: const ['SN', 'HHA'], planned: planned);
      expect(r.body, {
        'patientFormId': 77,
        'disciplines': [
          {
            'employeeTypeId': 11,
            'notesToClinician': '',
            'visits': [
              {'visiteDateTimeFrom': '2026-12-09T08:00:00.000Z', 'visitDateTimeTo': '2026-12-09T09:00:00.000Z'},
              {'visiteDateTimeFrom': '2026-12-16T08:00:00.000Z', 'visitDateTimeTo': '2026-12-16T09:00:00.000Z'},
            ],
          },
          {
            'employeeTypeId': 14,
            'notesToClinician': '',
            'visits': [
              {'visiteDateTimeFrom': '2026-12-10T13:30:00.000Z', 'visitDateTimeTo': '2026-12-10T14:00:00.000Z'},
            ],
          },
        ],
      });
      expect(r.localIds, {'0:0': -1, '0:1': -2, '1:0': -3});
    });

    test('400 errors map back to the visits', () {
      final errors = addWithVisitsErrors({
        'statusCode': 400,
        'errors': [
          {'disciplineIndex': 0, 'visitIndex': 1, 'message': 'Date is in the past.'},
          {'disciplineIndex': 1, 'visitIndex': null, 'message': 'Unknown discipline.'},
        ],
      }, {'0:0': -1, '0:1': -2, '1:0': -3});
      expect(errors.byVisit, {-2: 'Date is in the past.'});
      expect(errors.other, ['Unknown discipline.']);
    });

    test('order text lists each planned visit', () {
      final o = NewDisciplineOrder(
        added: const ['SN'],
        episode: OrderEpisode(DateTime(2026, 12, 7)),
        visits: [
          OrderVisit(id: -1, date: DateTime(2026, 12, 9), start: _eight, end: _nine, discipline: 'SN'),
          OrderVisit(id: 7, serverId: 7, date: DateTime(2026, 12, 9), start: _eight, end: _nine, discipline: 'PT'),
        ],
      );
      expect(o.summary, 'SN added · visits planned: SN 12/09/2026 8:00 AM-9:00 AM');
      final scheduled = NewDisciplineOrder(
          added: o.added, episode: o.episode, visits: o.visits, scheduled: true);
      expect(scheduled.summary, 'SN added · visits scheduled: SN 12/09/2026 8:00 AM-9:00 AM');
    });
  });

  testWidgets('care team → add SN → plan, view, move → save', (tester) async {
    final fake = _FakeSource();
    newDisciplineSourceFor = (_) => fake;
    bool? ticked;
    String? detail;
    await _pumpCheckbox(tester, (v, d) {
      ticked = v;
      if (d != null) detail = d;
    });

    await tester.tap(find.text('Add a New Discipline'));
    await _settle(tester);

    // Care team from the source; OT has no clinician yet.
    expect(find.text('Marrie Thomas'), findsOneWidget);
    expect(find.text('(2w4, 1w3)'), findsOneWidget);
    expect(find.text('Occupational Therapy'), findsOneWidget);
    expect(find.text('No clinician assigned'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ndDisciplineDropdown')));
    await _settle(tester);
    // PT and OT are on the care team, so not offered.
    expect(find.text('PT - Physical Therapy'), findsNothing);
    await tester.tap(find.text('SN - Skilled Nursing').last);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('ndAddDiscipline')));
    await _settle(tester);
    expect(find.text('Skilled Nursing'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndSubmit')));
    await _settle(tester);

    // Calendar with the server's visits.
    expect(find.text('Episode Starts'), findsOneWidget);
    expect(find.text('Visit #2 | PT'), findsOneWidget);

    // Completed visit: details only.
    await tester.tap(find.text('Visit #1 | OT'));
    await _settle(tester);
    expect(find.text('John Smith · Completed'), findsOneWidget);
    expect(find.byKey(const ValueKey('ndVisitSubmit')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ndVisitClose')));
    await _settle(tester);

    // Empty 12/09 → planned SN visit.
    await tester.tap(find.byKey(const ValueKey('ndDay-2026-12-09')));
    await _settle(tester);
    expect(find.text('12/09/2026'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
    await _settle(tester);
    expect(find.text('Visit #2 | SN'), findsOneWidget);
    expect(find.text('Planned · Unassigned'), findsOneWidget);

    // Server PT visit 12/17 → Cancel Visit (sent on Save).
    await tester.tap(find.text('Visit #4 | PT'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('ndCancelVisit')));
    await _settle(tester);
    expect(find.text('The visit on 12/17/2026 will be cancelled when you press Save.'),
        findsOneWidget);
    await tester.tap(find.text('Cancel Visit').last);
    await _settle(tester);
    expect(find.text('Visit #4 | PT'), findsNothing);
    expect(fake.cancels, isEmpty);

    // Server PT visit 12/10 → 12/15 with a reason.
    await tester.tap(find.text('Visit #3 | PT'));
    await _settle(tester);
    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndMoveReason')));
    await _settle(tester);
    await tester.tap(find.text('Patient request').last);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('ndDate')));
    await _settle(tester);
    await tester.tap(find.descendant(
        of: find.byType(DatePickerDialog), matching: find.text('15')));
    await _settle(tester);
    await tester.tap(find.text('OK'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
    await _settle(tester);
    expect(find.text('Moved · Marrie Thomas'), findsOneWidget);
    expect(fake.moves, isEmpty); // sent on Save only

    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);

    expect(fake.cancels, [(id: 103, reason: null)]);
    expect(fake.moves, [(id: 101, date: DateTime(2026, 12, 15), reason: 5)]);
    expect(fake.addCalls.single.added, ['SN']);
    expect(fake.addCalls.single.dates, [DateTime(2026, 12, 9)]);
    expect(ticked, isTrue);
    expect(detail, 'SN added · visits scheduled: SN 12/09/2026 8:00 AM-9:00 AM');
  });

  testWidgets('server refuses a visit: shown on it, fixed, saved again', (tester) async {
    final fake = _FakeSource(addResults: [
      const AddWithVisitsResult.failed('Some visits could not be scheduled.',
          visitErrors: {-1: 'Date is in the past.'}),
    ]);
    newDisciplineSourceFor = (_) => fake;
    String? detail;
    await _pumpCheckbox(tester, (_, d) {
      if (d != null) detail = d;
    });
    await _addSnAndPlan(tester);

    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);
    expect(find.text('Not everything was saved'), findsOneWidget);
    expect(find.textContaining('Date is in the past.'), findsOneWidget);
    await tester.tap(find.text('OK').last);
    await _settle(tester);

    // Still on the calendar; the visit carries the message.
    await tester.tap(find.text('Visit #2 | SN'));
    await _settle(tester);
    expect(find.text('Date is in the past.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);
    expect(fake.addCalls.length, 2);
    expect(detail, 'SN added · visits scheduled: SN 12/09/2026 8:00 AM-9:00 AM');
  });

  testWidgets('endpoint not deployed: kept in the order', (tester) async {
    final fake = _FakeSource(addResults: [
      const AddWithVisitsResult.notAvailable("The server can't schedule these visits yet."),
    ]);
    newDisciplineSourceFor = (_) => fake;
    bool? ticked;
    String? detail;
    await _pumpCheckbox(tester, (v, d) {
      ticked = v;
      if (d != null) detail = d;
    });
    await _addSnAndPlan(tester);

    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);
    expect(find.text('Kept in the order'), findsOneWidget);
    await tester.tap(find.text('OK').last);
    await _settle(tester);

    expect(ticked, isTrue);
    expect(detail, 'SN added · visits planned: SN 12/09/2026 8:00 AM-9:00 AM');
  });

  testWidgets('load error shows Try again, which reloads', (tester) async {
    final fake = _FakeSource(failSetup: true);
    newDisciplineSourceFor = (_) => fake;
    await _pumpCheckbox(tester, (_, __) {});

    await tester.tap(find.text('Add a New Discipline'));
    await _settle(tester);
    expect(find.text('The care team could not be loaded.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ndRetry')));
    await _settle(tester);
    expect(find.text('Marrie Thomas'), findsOneWidget);
    expect(fake.setupCalls, 2);
  });
}
