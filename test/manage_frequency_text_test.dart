import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_widgets/question_10032008.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/plan_of_care_disciplines.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/schedule_calendar_rules.dart';

void main() {
  // The server's colours, so the popup does not ask for them.
  setUp(() {
    rememberDisciplineColor('RN', '#112233');
    rememberDisciplineColor('LVN', '#445566');
    rememberDisciplineColor('HHA', '#778899');
    rememberDisciplineColor('PT', '#000000'); // the Schedule tab's pink wins
  });

  // The popup's days: from the Sunday on or before the 1st of this month.
  final days = generate70Days(DateTime.now());
  String wire(List<int> at) =>
      at.map((i) => DateFormat('MM-dd-yyyy').format(days[i].date)).join(',');

  /// [picked]: discipline → its picked days.
  QuestionWrapper question(Map<String, List<int>> picked) => QuestionWrapper(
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
                {'index': 0, 'label': e.key, 'value': wire(e.value), 'selected': e.value.isNotEmpty},
                {'index': 1, 'label': '', 'value': '', 'selected': false},
              ],
            }
        ],
      }));

  Future<void> open(WidgetTester tester, QuestionWrapper q, String discipline,
      {Size size = const Size(1600, 1000)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, __) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Question10032008(questionWrapper: q, templeteName: 'Recert'),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    final at = frequencyGroups(q.subQuestionWrappers)
        .indexWhere((g) => g.discipline == discipline);
    await tester.tap(find.text('Manage Frequency').at(at));
    await tester.pumpAndSettle();
  }

  Finder inPopup(Finder f) => find.descendant(of: find.byType(Dialog), matching: f);
  Finder inList(String text) =>
      find.descendant(of: find.byType(ListView), matching: find.text(text));

  /// [text] beside the tag of [discipline] in the left list.
  Finder inRow(String discipline, String text) => find.descendant(
      of: find
          .ancestor(of: inList(discipline), matching: find.byType(InkWell))
          .first,
      matching: find.text(text));

  Future<void> tapDay(WidgetTester tester, int i) async {
    await tester.tap(find
        .descendant(of: find.byType(GridView), matching: find.byType(InkWell))
        .at(i));
    await tester.pumpAndSettle();
  }

  String saved(QuestionWrapper q, String code) => q.subQuestionWrappers
      .map((r) => r.subQuestion.options.first)
      .firstWhere((o) => o.label == code)
      .value;
  bool ticked(QuestionWrapper q, String code) => q.subQuestionWrappers
      .map((r) => r.subQuestion.options.first)
      .firstWhere((o) => o.label == code)
      .selected;

  testWidgets('RN and LVN share one frequency, saved on the RN row', (tester) async {
    final q = question({'LVN': [8, 10], 'RN': [16]});
    await open(tester, q, 'SN');
    expect(find.text('Manage Frequency'), findsOneWidget); // one row: SN
    expect(find.text('(SN 2W1, 1W1)'), findsNWidgets(2)); // row + popup
    // Opening changes nothing.
    expect(saved(q, 'LVN'), wire([8, 10]));
    expect(saved(q, 'RN'), wire([16]));

    await tapDay(tester, 23);
    expect(find.text('(SN 2W1, 1W2)'), findsNWidgets(2));
    expect(saved(q, 'RN'), wire([8, 10, 16, 23]));
    expect(ticked(q, 'RN'), isTrue);
    expect(saved(q, 'LVN'), '');
    expect(ticked(q, 'LVN'), isFalse);

    // Every visit taken off: nothing is left ticked.
    for (final d in [8, 10, 16, 23]) {
      await tapDay(tester, d);
    }
    expect(saved(q, 'RN'), '');
    expect(q.isAnswered, isFalse);
  });

  testWidgets('first and last visit are the supervisor\'s', (tester) async {
    final q = question({'PTA': [16], 'PT': [8, 10], 'MSW': [9, 17]});
    await open(tester, q, 'PT');
    expect(find.textContaining('First and last visit'), findsNothing);
    expect(find.text('Visit#1 · PT'), findsOneWidget);
    expect(find.text('Visit#2'), findsOneWidget);
    expect(find.text('Visit#3 · PT'), findsOneWidget);

    // A later visit becomes the last one; an earlier one the first.
    await tapDay(tester, 20);
    await tapDay(tester, 7);
    expect(find.text('Visit#1 · PT'), findsOneWidget);
    expect(find.text('Visit#4'), findsOneWidget);
    expect(find.text('Visit#5 · PT'), findsOneWidget);

    // No assistant: no marks.
    await tester.tap(inList('MSW').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('First and last visit'), findsNothing);
    expect(find.text('Visit#1'), findsOneWidget);
    expect(find.text('Visit#2'), findsOneWidget);
  });

  test('one group per discipline, supervisor first; the tick covers both', () {
    final q = question({
      'AUD': [], 'COTA': [], 'HHA': [], 'LVN': [], 'OT': [], 'PT': [], 'PTA': [], 'RN': [], 'ST': [],
    });
    final groups = frequencyGroups(q.subQuestionWrappers);
    expect([
      for (final g in groups)
        '${g.discipline}: ${[for (final r in g.rows) r.subQuestion.options.first.label].join('+')}'
    ], ['SN: RN+LVN', 'PT: PT+PTA', 'OT: OT+COTA', 'ST: ST', 'HHA: HHA']);

    groups.first.toggleSelected();
    expect(ticked(q, 'RN'), isTrue);
    expect(ticked(q, 'LVN'), isFalse);
    groups.first.toggleSelected();
    expect(groups.first.selected, isFalse);

    // Only the assistant's row was sent: it holds the frequency.
    final lvn = question({'LVN': [8]});
    final g = frequencyGroups(lvn.subQuestionWrappers).single..toggleVisit(days[9].date);
    expect(g.frequency, 'SN 2W1');
    expect(saved(lvn, 'LVN'), wire([8, 9]));
  });

  testWidgets('one colour per discipline, as on the Schedule tab', (tester) async {
    final q = question({'HHA': [9], 'LVN': [8], 'OT': [], 'PT': [8, 10], 'RN': [10]});
    expect({for (final g in frequencyGroups(q.subQuestionWrappers)) g.discipline: g.color}, {
      'SN': const Color(0xFF112233), // the RN's
      'PT': scheduleDisciplineColors['PT'],
      'OT': scheduleDisciplineColors['OT'],
      'HHA': const Color(0xFF778899),
    });
    await open(tester, q, 'PT');
    Color? textColor(Finder f) => tester.widget<Text>(f).style!.color;
    expect(textColor(find.text('Visit#1 · PT')), scheduleDisciplineColors['PT']);

    // Days with other disciplines' visits picked here: a tag each, explained
    // on hover.
    Finder tags(String names) =>
        inPopup(find.byTooltip('Picked on this form: $names'));
    expect(tags('SN'), findsNWidgets(2)); // days 8 and 10
    expect(tags('HHA'), findsOneWidget); // day 9
    await tester.tap(inList('SN').first);
    await tester.pumpAndSettle();
    expect(textColor(find.text('Visit#1 · RN')), const Color(0xFF112233));
    expect(tags('PT'), findsNWidgets(2));
    expect(tags('SN'), findsNothing);
  });

  test('only a colour too light to read is darkened for text', () {
    FrequencyGroup group(String code) =>
        frequencyGroups(question({code: []}).subQuestionWrappers).single;
    rememberDisciplineColor('RN', '#A8D148');
    expect(group('RN').color, const Color(0xFFA8D148));
    expect(group('RN').textColor.computeLuminance(), lessThan(0.25));
    for (final code in ['PT', 'OT', 'ST']) {
      expect(group(code).textColor, group(code).color);
    }
  });

  testWidgets('left section: every discipline with its frequency', (tester) async {
    final q = question({
      'AUD': [], 'DME': [], 'HHA': [8, 10, 15, 17], 'LVN': [], 'MSW': [], 'OT': [],
      'PT': [9], 'PTA': [], 'RN': [8, 10, 16], 'ST': [],
    });
    await open(tester, q, 'PT');
    expect(find.text('Manage Frequency'), findsNWidgets(6)); // AUD, DME hidden

    // Those with visits first, then the rest.
    final list = tester.widgetList<Text>(
        find.descendant(of: find.byType(ListView), matching: find.byType(Text)));
    expect([for (final t in list) t.data], [
      'SN', '2W1, 1W1', 'PT', '1W1', 'HHA', '2W2', //
      'OT', '—', 'ST', '—', 'MSW', '—',
    ]);

    // Clicking a day updates the list.
    await tapDay(tester, 16);
    expect(inRow('PT', '1W2'), findsOneWidget);

    // Tapping a discipline shows it on the calendar and in the dropdown.
    await tester.tap(inList('OT'));
    await tester.pumpAndSettle();
    expect(inPopup(find.textContaining('Visit#')), findsNothing);
    expect(inPopup(find.text('OT', findRichText: true)), findsNWidgets(2));
    await tapDay(tester, 9);
    expect(inRow('OT', '1W1'), findsOneWidget);
    expect(inRow('PT', '1W2'), findsOneWidget); // PT untouched
    expect(tester.takeException(), isNull);
  });

  testWidgets('extra disciplines hidden, unless filled in on this form',
      (tester) async {
    final q = question({'AUD': [], 'BC': [8], 'CH': [], 'PT': [9], 'RD': []});
    await open(tester, q, 'PT');
    expect(find.text('Manage Frequency'), findsNWidgets(3));
    expect(inRow('BC', '1W1'), findsOneWidget);
    expect(inList('AUD'), findsNothing);
    expect(inList('CH'), findsNothing);
    // Clearing its last visit keeps it until the popup closes.
    await tester.tap(inList('BC').first);
    await tester.pumpAndSettle();
    await tapDay(tester, 8);
    expect(inList('BC'), findsOneWidget);
    // The saved answer still has every row.
    expect(q.subQuestionWrappers, hasLength(5));
  });

  test('new form: extras hidden; no known discipline: all are shown', () {
    List<String> shown(List<String> all) => [
          for (final r in planOfCareRows(
              question({for (final d in all) d: []}).subQuestionWrappers))
            r.subQuestion.options.first.label,
        ];
    expect(shown(['AUD', 'COTA', 'DME', 'RN', 'MD', 'ST']), ['COTA', 'RN', 'ST']);
    expect(shown(['XX', 'YY']), ['XX', 'YY']);
  });

  for (final w in [900.0, 1280.0, 1440.0]) {
    testWidgets('fits a ${w.toInt()} px wide screen', (tester) async {
      final q = question({'PT': [1, 2, 8, 15, 16, 17], 'OT': []});
      await open(tester, q, 'PT', size: Size(w, 900));
      expect(inRow('PT', '2W1, 1W1, 3W1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('phone: no left section, the dropdown only', (tester) async {
    await open(tester, question({'PT': [8], 'OT': []}), 'PT', size: const Size(600, 850));
    expect(find.text('Disciplines'), findsNothing);
    expect(find.text('Select Discipline'), findsOneWidget);
    // The legend: the disciplines with visits.
    expect(inPopup(find.text('PT')), findsWidgets);
    expect(inPopup(find.text('OT')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
