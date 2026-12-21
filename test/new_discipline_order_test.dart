import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

Future<void> _settle(WidgetTester tester) async {
  // The app bar animates, so no pumpAndSettle.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('rules', () {
    test('only "Add a New Discipline" opens the popup', () {
      expect(isAddNewDiscipline('Add a New Discipline'), isTrue);
      expect(isAddNewDiscipline('<b>Add a New Discipline</b> '), isTrue);
      expect(isAddNewDiscipline('Edit Frequencies'), isFalse);
    });

    test('dropdown leaves out the care team and what was added', () {
      expect(availableDisciplines(['PT', 'OT', 'ST'], ['SN']),
          ['MSW', 'HHA', 'RD']);
    });

    test('visits are numbered by day then start time', () {
      final d = DateTime(2026, 12, 1);
      final n = visitNumbers([
        OrderVisit(id: 1, date: DateTime(2026, 12, 2), start: const TimeOfDay(hour: 8, minute: 0), end: const TimeOfDay(hour: 9, minute: 0), discipline: 'PT'),
        OrderVisit(id: 2, date: d, start: const TimeOfDay(hour: 10, minute: 0), end: const TimeOfDay(hour: 11, minute: 0), discipline: 'OT'),
        OrderVisit(id: 3, date: d, start: const TimeOfDay(hour: 8, minute: 0), end: const TimeOfDay(hour: 9, minute: 0), discipline: 'SN'),
      ]);
      expect(n, {3: 1, 2: 2, 1: 3});
    });

    test('episode is 60 days; calendar runs Sunday to Saturday', () {
      final e = OrderEpisode(DateTime(2026, 3, 4)); // a Wednesday
      expect(e.dayNumber(DateTime(2026, 3, 4)), 1);
      expect(e.dayNumber(DateTime(2026, 5, 2)), 60);
      expect(e.dayNumber(DateTime(2026, 5, 3)), 0);
      final days = e.calendarDays();
      expect(days.first, DateTime(2026, 3, 1));
      expect(days.length % 7, 0);
      expect(days.last.weekday, DateTime.saturday);
    });
  });

  testWidgets('tick → add SN → calendar → add, edit, save', (tester) async {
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

    bool? ticked;
    String? detail;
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
            onTap: (v, _) => ticked = v,
            onPopupValueChange: (v) => detail = v,
          ),
        ),
      ),
      ),
    ));

    await tester.tap(find.text('Add a New Discipline'));
    await _settle(tester);

    // Add popup: care team listed, Add + Submit disabled.
    expect(find.text('Existing Disciplines:'), findsOneWidget);
    expect(find.text('Marrie Thomas'), findsOneWidget);
    OutlinedButton addButton() => tester.widget<OutlinedButton>(find.descendant(
        of: find.byKey(const ValueKey('ndAddDiscipline')),
        matching: find.byType(OutlinedButton)));
    expect(addButton().onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('ndDisciplineDropdown')));
    await _settle(tester);
    await tester.tap(find.text('SN - Skilled Nursing').last);
    await _settle(tester);
    expect(addButton().onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('ndAddDiscipline')));
    await _settle(tester);
    expect(find.text('Skilled Nursing'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ndSubmit')));
    await _settle(tester);

    // Calendar.
    expect(find.text('Episode Starts'), findsOneWidget);
    expect(find.text('SN (new)'), findsOneWidget);

    // Save with no SN visit → warning, stays.
    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);
    expect(find.text('No visits yet'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await _settle(tester);

    // Empty first day → Add popup, defaults SN 8-9.
    final start = DateTime(ClinicTime.today().year, ClinicTime.today().month,
        ClinicTime.today().day - 7);
    await tester.tap(find.byKey(ValueKey('ndDay-${ClinicTime.ymd(start)}')));
    await _settle(tester);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('8:00 AM'), findsOneWidget);
    expect(find.text('9:00 AM'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
    await _settle(tester);

    // The new visit is the first of the episode: Visit #1 | SN, Unassigned.
    expect(find.text('Visit #1 | SN'), findsOneWidget);
    expect(find.text('Unassigned'), findsOneWidget);

    // Filled day → Edit popup.
    await tester.tap(find.text('Visit #1 | SN'));
    await _settle(tester);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Cancel Visit'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ndVisitSubmit')));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('ndCalendarSave')));
    await _settle(tester);

    expect(ticked, isTrue);
    expect(detail, 'SN added · 1 new visit scheduled');
  });
}
