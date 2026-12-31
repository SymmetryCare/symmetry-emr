import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10032008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_setup.dart';

// The visits planned on a recert are the next episode's. SOC 11/04/2026:
// episode 1 ends 01/02/2027, episode 2 is 01/03/2027 to 03/03/2027.

final _ep1Start = DateTime(2026, 11, 4);
final _ep1End = DateTime(2027, 1, 2);
final _ep2Start = DateTime(2027, 1, 3);
final _ep2End = DateTime(2027, 3, 3);

Map<String, dynamic> _row(int no, String from, String to,
        {bool current = false, int chart = 1}) =>
    {
      'pt_episodeId': chart * 100 + no,
      'episode_id': no,
      'chart_id': chart,
      'label': '',
      'episodeFrom': '${from}T00:00:00.000Z',
      'episodeTo': '${to}T23:59:59.999Z',
      'is_current': current,
    };

EpisodeChartDropdownData _ep(int no, String from, String to,
        {bool current = false, int chart = 1}) =>
    EpisodeChartDropdownData(
      ptEpisodeId: chart * 100 + no,
      episodeId: no,
      chartId: chart,
      label: '',
      episodeFrom: '${from}T00:00:00.000Z',
      episodeTo: '${to}T23:59:59.999Z',
      isCurrent: current,
    );

/// Answers the calendar's reads and keeps the paths asked for.
class _Server implements HttpClientAdapter {
  _Server({
    this.formId = 47,
    this.visitDate = '2026-12-29T09:00:00.000Z',
    this.episodeId = 1,
    required this.episodes,
    this.visits = const [],
  });

  final int formId;
  final String? visitDate;
  final int episodeId;
  final List<Map<String, dynamic>> episodes;

  /// (day, discipline)
  final List<(String, String)> visits;
  final asked = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? body,
      Future<void>? cancel) async {
    final url = options.uri.toString();
    asked.add(url);
    Object? answer;
    if (url.contains('chart-dropdown')) {
      answer = episodes;
    } else if (url.contains('calendar')) {
      final days = RegExp(r'\d{4}-\d{2}-\d{2}')
          .allMatches(url)
          .map((m) => m.group(0)!)
          .toList();
      answer = [
        for (final (i, v) in visits.indexed)
          if (v.$1.compareTo(days.first) >= 0 && v.$1.compareTo(days.last) <= 0)
            {
              'visitId': i + 1,
              'visiteDateTimeFrom': '${v.$1}T09:00:00.000Z',
              'visitDateTimeTo': '${v.$1}T10:00:00.000Z',
              'employeeType': {'abbreviation': v.$2, 'color': '#527FB9'},
              'employee': {'firstName': 'Test', 'lastName': 'Clinician'},
            }
      ];
    } else if (url.contains('patient-form')) {
      answer = {
        'patient_form_id': 5,
        'form_id': formId,
        'patient_id': 77,
        'chart_id': 1,
        'episode_id': episodeId,
        'visit_date': visitDate,
        'assigned_to': {
          'clinician': {'staff_id': 1, 'name': 'Test', 'abbreviation': 'RN'}
        },
      };
    }
    return ResponseBody.fromString(
        jsonEncode(answer ?? {}), answer == null ? 404 : 200,
        headers: {
          'content-type': ['application/json'],
        });
  }
}

Future<void> _pumpHost(WidgetTester tester, HttpClientAdapter server,
    void Function(BuildContext) onOpen) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  tester.view.physicalSize = const Size(1500, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.toString().contains('overflowed')) return;
    onError?.call(details);
  };
  addTearDown(() => FlutterError.onError = onError);
  await tester.pumpWidget(ScreenUtilInit(
    designSize: const Size(360, 690),
    builder: (_, __) => MaterialApp(
      home: Builder(builder: (context) {
        Api(context);
        Api.dio.httpClientAdapter = server;
        return Scaffold(
          body: TextButton(
              onPressed: () => onOpen(context), child: const Text('Open')),
        );
      }),
    ),
  ));
}

Future<void> _settle(WidgetTester tester) async {
  // The (made-up) server answers in real time, several reads in a row.
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

QuestionWrapper _question(int id, Map<String, String> picked) =>
    QuestionWrapper(
        question: QuestionDataModel.fromJson({
      'question_type_id': id,
      'type': 'STATIC',
      'question_type': 'COMPREHENSIVE',
      'title': 'Frequency/Duration',
      'questions': [
        for (final (i, e) in picked.entries.indexed)
          {
            'question_id': i + 1,
            'type': 'STATIC',
            'title': '',
            'options': [
              {
                'index': 0,
                'label': e.key,
                'value': e.value,
                'selected': e.value.isNotEmpty,
              },
              {'index': 1, 'label': '', 'value': '', 'selected': false},
            ],
          }
      ],
    }));

String _dates(QuestionWrapper q, [int row = 0]) =>
    q.subQuestionWrappers[row].subQuestion.options.first.value;

void main() {
  final ep1 = _ep(1, '2026-11-04', '2027-01-02');
  final ep2 = _ep(2, '2027-01-03', '2027-03-03');

  group('the episode a recert closes', () {
    EpisodeChartDropdownData? of(List<EpisodeChartDropdownData> list,
            {DateTime? visit, int id = 0, DateTime? today}) =>
        recertEpisode(list,
            chartId: 1, episodeId: id, visitDate: visit, today: today);

    test('is the one its visit is in, on the first and the last day', () {
      expect(of([ep1], visit: DateTime(2026, 12, 29, 9)), ep1);
      expect(of([ep1, ep2], visit: DateTime(2027, 1, 2, 18)), ep1);
    });

    test('also when documented late, or saved under the next episode', () {
      final marked = _ep(2, '2027-01-03', '2027-03-03', current: true);
      expect(of([ep1, marked], visit: DateTime(2026, 12, 29), id: 2), ep1);
    });

    test('a visit after the last day closes the episode that ended', () {
      expect(of([ep1], visit: DateTime(2027, 1, 5)), ep1);
    });

    test('no visit date: the form\'s episode, else the one in effect', () {
      final today = DateTime(2027, 1, 10);
      expect(of([ep1, ep2], id: 1, today: today), ep1);
      expect(of([ep1, ep2], today: today), ep2);
      expect(of([]), isNull);
    });

    test('another chart is left out', () {
      final old = _ep(1, '2026-10-01', '2027-01-05', chart: 9);
      expect(of([old, ep1], visit: DateTime(2026, 12, 29)), ep1);
    });
  });

  test('the next episode is the 60 days after it', () {
    for (final (from, to, start, end) in [
      ('2026-11-04', '2027-01-02', _ep2Start, _ep2End),
      // Over the clock change (2.2's dates).
      ('2026-12-19', '2027-02-16', DateTime(2027, 2, 17), DateTime(2027, 4, 17)),
      ('2028-02-01', '2028-03-31', DateTime(2028, 4, 1), DateTime(2028, 5, 30)),
    ]) {
      final next = episodeAfter(_ep(1, from, to))!;
      expect((next.start, next.end), (start, end));
    }
    expect(episodeAfter(null), isNull);
  });

  test('the recert questions are those of the recert forms', () {
    expect(recertFrequencyQuestions.every(frequencyQuestionDiscipline.containsKey),
        isTrue);
    expect(recertFrequencyQuestions.contains(300547007), isFalse); // Evaluation
  });

  group('loading', () {
    Future<FrequencyCalendarSetup> load(
        WidgetTester tester, _Server server) async {
      late FrequencyCalendarSetup setup;
      await _pumpHost(tester, server, (context) async {
        setup = await loadFrequencyCalendarSetup(context, 5);
      });
      await tester.tap(find.text('Open'));
      await _settle(tester);
      return setup;
    }

    const visits = [
      ('2026-12-30', 'PT'),
      ('2027-01-02', 'RN'),
      ('2027-01-04', 'HHA'),
      ('2027-03-04', 'OT'),
    ];

    for (final formId in recertFormIds) {
      testWidgets('form $formId: the episode after the visit\'s',
          (tester) async {
        // Episode 2 is not created yet.
        final server = _Server(
            formId: formId,
            episodes: [_row(1, '2026-11-04', '2027-01-02', current: true)],
            visits: visits);
        final setup = await load(tester, server);
        expect(setup.nextEpisode, isTrue);
        expect(setup.episodeStart, _ep2Start);
        expect(setup.episodeEnd, _ep2End);
        expect(setup.clinicianCode, 'RN');
        expect([for (final v in setup.visits) v.discipline], ['HHA']);
        expect([for (final v in setup.earlierVisits) v.discipline],
            ['PT', 'SN']);
      });
    }

    testWidgets('documented on day 63, episode 2 running: still episode 2',
        (tester) async {
      final setup = await load(
          tester,
          _Server(episodeId: 2, episodes: [
            _row(1, '2026-11-04', '2027-01-02'),
            _row(2, '2027-01-03', '2027-03-03', current: true),
          ]));
      expect(setup.episodeStart, _ep2Start);
      expect(setup.episodeEnd, _ep2End);
    });

    // Physician Order, plain ROC, Evaluation: as before.
    for (final formId in [73, 6, 24]) {
      testWidgets('form $formId: the episode in effect', (tester) async {
        final setup = await load(
            tester,
            _Server(formId: formId, visits: visits, episodes: [
              _row(1, '2026-11-04', '2027-01-02', current: true),
              _row(2, '2027-01-03', '2027-03-03'),
            ]));
        expect(setup.nextEpisode, isFalse);
        expect(setup.episodeStart, _ep1Start);
        expect(setup.episodeEnd, _ep1End);
        expect([for (final v in setup.visits) v.discipline], ['PT', 'SN']);
        expect(setup.earlierVisits, isEmpty);
      });
    }

    testWidgets('no episode at all: no days', (tester) async {
      final setup = await load(tester, _Server(episodes: []));
      expect(setup.nextEpisode, isTrue);
      expect(setup.episodeStart, isNull);
    });
  });

  group('the calendar', () {
    final next = FrequencyCalendarSetup(
      episodeStart: _ep2Start,
      episodeEnd: _ep2End,
      nextEpisode: true,
      clinicianCode: 'RN',
      earlierVisits: [PatientDayVisit(DateTime(2026, 12, 30), 'PT')],
    );

    Future<QuestionWrapper> open(
      WidgetTester tester, {
      required Future<FrequencyCalendarSetup> Function() setup,
      int question = 470773008,
      Map<String, String> picked = const {'SN': '', 'PT': ''},
      bool replacesOpenVisits = false,
    }) async {
      final q = _question(question, picked);
      await _pumpHost(
        tester,
        _Server(episodes: []),
        (context) => showDialog<void>(
          context: context,
          builder: (_) => CalenderPopup(
            questionWrapper: q,
            templeteName: 'OASIS RN Recert',
            discipline: 'SN',
            patientFormId: 5,
            requireMinVisits: true,
            replacesOpenVisits: replacesOpenVisits,
            loadSetup: (_, __) => setup(),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await _settle(tester);
      return q;
    }

    Finder cell(String text) =>
        find.byWidgetPredicate((w) => w is Text && w.data?.trim() == text);

    testWidgets('says which episode, and takes only its days', (tester) async {
      final q = await open(tester, setup: () async => next);
      expect(
          find.textContaining('Next episode: 01/03/2027 to 03/03/2027'),
          findsOneWidget);
      expect(cell('2026'), findsNothing);

      // 01/03/2027 is a Sunday, so the calendar starts on it.
      await tester.tap(cell('3').first);
      await tester.tap(cell('6').first);
      await _settle(tester);
      expect(_dates(q), '');

      // The last week also shows 03/04 to 03/06: after the episode.
      final grid = find.byType(GridView);
      await tester.drag(grid, const Offset(0, -3000));
      await _settle(tester);
      await tester.tap(cell('4').last);
      await tester.tap(cell('3').last);
      await _settle(tester);
      expect(_dates(q), '');

      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(_dates(q), '01-03-2027,01-06-2027,03-03-2027');
      expect(find.byType(CalenderPopup), findsNothing);
    });

    testWidgets('PT seen in episode 1 is on the case: the RN plots none',
        (tester) async {
      final q = await open(tester, setup: () async => next);
      await tester.tap(find.text('PT').first);
      await _settle(tester);
      expect(find.textContaining('PT is already ordered'), findsOneWidget);
      await tester.tap(cell('6').first);
      await _settle(tester);
      expect(_dates(q, 1), '');
    });

    testWidgets('days saved in episode 1 must be removed first',
        (tester) async {
      final q = await open(tester, setup: () async => next, picked: {
        'SN': '01-04-2027,01-07-2027',
        'PT': '',
        'HHA': '12-30-2026,01-05-2027,01-08-2027',
      });
      expect(find.textContaining('outside the next episode'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.byType(CalenderPopup), findsOneWidget);

      await tester.tap(find.text('Remove them'));
      await _settle(tester);
      expect(find.textContaining('outside the next episode'), findsNothing);
      expect(_dates(q), '01-04-2027,01-07-2027');
      expect(_dates(q, 2), '12-30-2026,01-05-2027,01-08-2027');
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(_dates(q, 2), '01-05-2027,01-08-2027');
      expect(find.byType(CalenderPopup), findsNothing);
    });

    testWidgets('no day before the next episode is known', (tester) async {
      final q = await open(tester,
          setup: () async => FrequencyCalendarSetup.none);
      expect(find.textContaining('could not be loaded'), findsOneWidget);
      await tester.tap(cell('15').first);
      await _settle(tester);
      expect(_dates(q), '');
      // It can still be closed.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await _settle(tester);
    });

    testWidgets('an Evaluation and a Physician Order are not limited',
        (tester) async {
      final current = FrequencyCalendarSetup(
          episodeStart: _ep1Start, episodeEnd: _ep1End, clinicianCode: 'RN');
      for (final order in [false, true]) {
        final q = await open(tester,
            setup: () async => current,
            question: order ? 470773008 : 300547007,
            replacesOpenVisits: order);
        expect(find.textContaining('Next episode'), findsNothing);
        await tester.tap(cell('5').first);
        await _settle(tester);
        expect(_dates(q), '');
        await tester.tap(find.text('Save'));
        await _settle(tester);
        expect(_dates(q), '11-05-2026');
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
