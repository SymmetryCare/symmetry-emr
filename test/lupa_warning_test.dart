import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10032008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_rules.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_warning.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_calendar.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_frequency_calendar.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_frequency_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/plan_of_care_disciplines.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/patient_schedule_home.dart';

/// No request leaves the test.
class _Offline implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? body,
          Future<void>? cancel) async =>
      ResponseBody.fromString('{}', 404, headers: {
        'content-type': ['application/json'],
      });
}

const _warning = 'Heads up, this creates a LUPA. ';
final _banner = find.textContaining(_warning);
const _ask = 'Heads up, this creates a LUPA';

Future<void> _settle(WidgetTester tester) async {
  // The (refused) request for the clinician rules answers in real time.
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester tester, Widget screen,
    {Size size = const Size(1500, 1000)}) async {
  await _openFrom(tester, (context) {
    showDialog<Object?>(context: context, builder: (_) => screen);
  }, size: size);
}

Future<void> _openFrom(WidgetTester tester, void Function(BuildContext) open,
    {Size size = const Size(1500, 1000)}) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  tester.view.physicalSize = size;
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
        Api.dio.httpClientAdapter = _Offline();
        return Scaffold(
          body: TextButton(
            onPressed: () => open(context),
            child: const Text('Open'),
          ),
        );
      }),
    ),
  ));
  await tester.tap(find.text('Open'));
  await _settle(tester);
}

QuestionWrapper _question(Map<String, String> picked) => QuestionWrapper(
        question: QuestionDataModel.fromJson({
      'question_type_id': 470773008,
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

void main() {
  final today = ClinicTime.today();
  // The episode's first day is today, so nothing is past.
  final start = today;
  DateTime n(int day) => DateTime(start.year, start.month, start.day + day - 1);
  final episode = LupaEpisode(
      start: start, end: n(60), first30Threshold: 3, second30Threshold: 2);

  setUpAll(() => rememberDisciplineColor('SN', '#527FB9'));

  group('Manage Frequency', () {
    Finder dayCell(DateTime d) => find.byWidgetPredicate((w) =>
        w is Text &&
        w.data?.trim() == (d.day == 1 ? '${_month(d)} 1' : '${d.day}'));

    Future<QuestionWrapper> open(WidgetTester tester, LupaEpisode? lupa) async {
      final question = _question({'SN': '', 'PT': ''});
      await _open(
        tester,
        CalenderPopup(
          questionWrapper: question,
          templeteName: 'OASIS RN Recert',
          discipline: 'SN',
          patientFormId: 5,
          loadSetup: (_, __) async => FrequencyCalendarSetup(
            episodeStart: start,
            episodeEnd: n(60),
            nextEpisode: true,
            visits: [PatientDayVisit(n(1), 'PT', completed: true)],
            clinicianCode: 'RN',
            lupa: lupa,
          ),
        ),
      );
      return question;
    }

    testWidgets('warns while a period is short, not once it has enough',
        (tester) async {
      await open(tester, episode);
      expect(_banner, findsNothing); // nothing picked yet

      await tester.tap(dayCell(n(2)).first);
      await _settle(tester);
      expect(find.textContaining('1st 30 days: 2 of 3 visits'), findsOneWidget);

      await tester.tap(dayCell(n(3)).first);
      await _settle(tester);
      expect(_banner, findsNothing);
      // Enough visits: closes without asking.
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.byType(CalenderPopup), findsNothing);
      expect(find.text(_ask), findsNothing);
    });

    testWidgets('saving with a LUPA asks; Change stays, Keep it saves',
        (tester) async {
      final question = await open(tester, episode);
      final sn = frequencyGroups(question.subQuestionWrappers).first;
      await tester.tap(dayCell(n(2)).first);
      await _settle(tester);
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.text(_ask), findsOneWidget);
      expect(find.textContaining('Change your frequency?'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await _settle(tester);
      expect(find.byType(CalenderPopup), findsOneWidget);
      expect(sn.visits, isEmpty);

      // X on the question stays, too.
      await tester.tap(find.text('Save'));
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await _settle(tester);
      expect(find.text(_ask), findsNothing);
      expect(find.byType(CalenderPopup), findsOneWidget);

      await tester.tap(find.text('Save'));
      await _settle(tester);
      await tester.tap(find.text('Keep it'));
      await _settle(tester);
      expect(find.byType(CalenderPopup), findsNothing);
      expect(sn.visits, [n(2)]);
    });

    testWidgets('no threshold from the backend: nothing', (tester) async {
      await open(tester, null);
      await tester.tap(dayCell(n(2)).first);
      await _settle(tester);
      expect(_banner, findsNothing);
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.byType(CalenderPopup), findsNothing);
    });

    for (final (label, size) in [
      ('phone', const Size(390, 844)),
      ('tablet', const Size(1024, 800)),
      ('desktop', const Size(1500, 1000)),
    ]) {
      testWidgets('Cancel discards and Save commits on $label', (tester) async {
        final question = _question({'SN': '', 'PT': ''});
        final sn = frequencyGroups(question.subQuestionWrappers).first;
        await _open(
          tester,
          CalenderPopup(
            questionWrapper: question,
            templeteName: 'Manage Frequency',
            discipline: 'SN',
            patientFormId: 5,
            requireMinVisits: true,
            loadSetup: (_, __) async => FrequencyCalendarSetup(
              episodeStart: start,
              episodeEnd: n(60),
              clinicianCode: 'RN',
            ),
          ),
          size: size,
        );
        final secondDay = dayCell(n(2)).first;
        final thirdDay = dayCell(n(3)).first;
        expect(find.text('Cancel').hitTestable(), findsOneWidget);
        expect(find.text('Save').hitTestable(), findsOneWidget);
        final cancel =
            tester.getRect(find.widgetWithText(FilledButton, 'Cancel'));
        final save = tester.getRect(find.widgetWithText(FilledButton, 'Save'));
        expect(cancel.center.dy, closeTo(save.center.dy, 1));
        expect(cancel.right, lessThan(save.left));
        expect(cancel.size, save.size);
        expect(save.width, lessThanOrEqualTo(104));

        await tester.tap(secondDay);
        await tester.pump();
        expect(sn.visits, isEmpty);
        await tester.tap(find.text('Save'));
        await _settle(tester);
        expect(find.textContaining('A frequency needs at least two visits'),
            findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await _settle(tester);
        expect(find.byType(CalenderPopup), findsNothing);
        expect(sn.visits, isEmpty);

        await tester.tap(find.text('Open'));
        await _settle(tester);
        await tester.tap(secondDay);
        await tester.pump();
        await tester.tap(thirdDay);
        await tester.pump();
        await tester.tap(find.text('Save'));
        await _settle(tester);
        expect(find.byType(CalenderPopup), findsNothing);
        expect(sn.visits, [n(2), n(3)]);
      });
    }

    testWidgets('desktop back discards a draft', (tester) async {
      final question = await open(tester, episode);
      await tester.tap(dayCell(n(2)).first);
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await _settle(tester);
      expect(find.text(_ask), findsNothing);
      expect(find.byType(CalenderPopup), findsNothing);
      expect(frequencyGroups(question.subQuestionWrappers).first.visits, isEmpty);
    });

    testWidgets('Physician Order only gets a frequency on Save, even with no open visits',
        (tester) async {
      String? result = 'not closed';
      await _openFrom(tester, (context) async {
        result = await openOrderFrequencyCalendar(
          context,
          patientFormId: 5,
          loadSetup: (_, __) async => FrequencyCalendarSetup(
            episodeStart: start,
            episodeEnd: n(60),
            clinicianCode: 'RN',
          ),
        );
      });
      await tester.tap(dayCell(n(2)).first);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(result, isNull);

      await tester.tap(find.text('Open'));
      await _settle(tester);
      await tester.tap(dayCell(n(3)).first);
      await tester.pump();
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(parseOrderFrequencyDetail(result!), {'SN': [n(3)]});
    });
  });

  testWidgets('Patient Calendar: moving a visit clears the warning',
      (tester) async {
    // The second 30 days start on the 10th of next month. Two visits before
    // it (3 needed), three after it (2 needed).
    DateTime next(int day) => DateTime(today.year, today.month + 1, day);
    final from = next(10 - 30);
    final at = {1: next(3), 2: next(5), 3: next(20), 4: next(21), 5: next(22)};
    ClinicianCalendarVisitData visit(int id) {
      final start = DateTime(at[id]!.year, at[id]!.month, at[id]!.day, 9);
      return ClinicianCalendarVisitData(
        visitId: id,
        patientName: 'Clinician$id Test',
        discipline: 'RN',
        visitTypeName: 'Revisit',
        visiteDateTimeFrom: ClinicTime.toWire(start),
        visitDateTimeTo: ClinicTime.toWire(start.add(const Duration(hours: 1))),
        isVisitCompleted: false,
        isVisitMissed: false,
      );
    }

    await _open(
      tester,
      PatientCalendarPopup(
        patientId: 1,
        patientName: 'Test Patient',
        dueDate: next(15),
        loadLupa: (_) async => LupaEpisode(
          start: from,
          end: DateTime(from.year, from.month, from.day + 59),
          first30Threshold: 3,
          second30Threshold: 2,
        ),
        loadVisits: (_, __, ___) async => [for (final id in at.keys) visit(id)],
        moveVisit: (_, v, s, e, __) async {
          at[v.visitId!] = DateUtils.dateOnly(s);
          return null;
        },
      ),
    );
    expect(find.textContaining('1st 30 days: 2 of 3 visits'), findsOneWidget);

    final card = find.text('Clinician3 · 9:00 AM');
    final gesture = await tester.startGesture(tester.getCenter(card));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.text('8')));
    await tester.pump();
    await gesture.up();
    await _settle(tester);
    await tester.tap(find.text('Yes, Move'));
    await _settle(tester);
    expect(at[3], next(8));
    expect(_banner, findsNothing);
  });

  testWidgets('Add a New Discipline: the visits left on it are counted',
      (tester) async {
    await _open(
      tester,
      NewDisciplineCalendarScreen(
        setup: NewDisciplineSetup(
          patientId: 1,
          careTeam: const [],
          options: const [DisciplineOption(id: 1, code: 'SN', name: 'Nursing')],
          episode: OrderEpisode(start, n(60)),
          lupa: episode,
        ),
        source: _NoVisits(),
        added: const ['SN'],
        planned: const [],
      ),
    );
    expect(_banner, findsNothing);
    Future<void> plan(DateTime day) async {
      final cell = find.byKey(ValueKey('ndDay-${ClinicTime.ymd(day)}'));
      await tester.ensureVisible(cell);
      await tester.tap(cell);
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
      await _settle(tester);
    }

    await plan(n(2));
    expect(find.textContaining('1st 30 days: 1 of 3 visits'), findsOneWidget);
    await plan(n(3));
    await plan(n(4));
    expect(_banner, findsNothing);
  });

  group('Schedule tab line', () {
    LupaPeriodData p(int done, int planned, int? needed) => LupaPeriodData(
        dateFrom: '',
        dateTo: '',
        completedVisits: done,
        totalVisits: planned,
        threshold: needed);

    Future<TextSpan> line(
        WidgetTester tester, LupaPeriodData a, LupaPeriodData b) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: LupaLine(first30: a, second30: b))));
      final text = tester.widget<Text>(find.descendant(
          of: find.byType(LupaLine), matching: find.byType(Text)));
      return text.textSpan! as TextSpan;
    }

    testWidgets('visits done of the visits needed', (tester) async {
      final span = await line(tester, p(3, 6, 5), p(0, 1, 3));
      expect(span.toPlainText(), 'LUPA: 1st 30: 3 of 5, 2nd 30: 0 of 3');
      expect(span.children![1].style!.color, const Color(0xFF008000));
      expect(span.children![2].style!.color, const Color(0xFFD32F2F));
      expect(find.byType(Tooltip), findsOneWidget);
    });

    testWidgets('no threshold: the count alone, as before', (tester) async {
      final span = await line(tester, p(6, 6, null), p(2, 2, null));
      expect(span.toPlainText(), 'LUPA: 1st 30 - 6, 2nd 30 - 2');
      expect(find.byType(Tooltip), findsNothing);
    });
  });

  testWidgets('no risks: no banner', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LupaWarning([])));
    expect(_banner, findsNothing);
  });
}

String _month(DateTime d) => const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][d.month - 1];

class _NoVisits implements NewDisciplineSource {
  @override
  Future<List<OrderVisit>> loadVisits(
          BuildContext context, NewDisciplineSetup setup) async =>
      [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
