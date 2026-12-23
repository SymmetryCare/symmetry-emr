import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_calendar_popup.dart';

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_SDK_DIR'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final f = File('$dir/Roboto-$w.ttf');
    if (f.existsSync()) {
      roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
    }
  }
  await roboto.load();
  final icons = File('$dir/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(
              Future.value(ByteData.view(icons.readAsBytesSync().buffer))))
        .load();
  }
}

final _shot = GlobalKey();

/// The patient's care team as the API names it: a PTA twice a week and an
/// OT once a week around the due date.
Future<List<ClinicianCalendarVisitData>?> _fakeVisits(
    BuildContext context, DateTime from, DateTime to) async {
  final visits = <ClinicianCalendarVisitData>[];
  for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
    final (name, abbr, role, color, hour) = switch (d.weekday) {
      DateTime.monday || DateTime.thursday => (
          'Jackie Lopez',
          'PTA',
          'Physical Therapist Assistant',
          '#9b51e0',
          10
        ),
      DateTime.wednesday => (
          'Maria Chen',
          'OT',
          'Occupational Therapist',
          '#f2994a',
          13
        ),
      _ => ('', '', '', '', 0),
    };
    if (name.isEmpty) continue;
    final at = DateTime(d.year, d.month, d.day, hour, 30);
    visits.add(ClinicianCalendarVisitData(
      visitId: at.millisecondsSinceEpoch ~/ 60000,
      patientId: 1045503,
      patientName: name,
      patientImgUrl: '',
      primaryDiagnosis: role,
      visitTypeName: 'Revisit',
      discipline: abbr,
      disciplineColor: color,
      visiteDateTimeFrom: ClinicTime.toWire(at),
      visitDateTimeTo: ClinicTime.toWire(at.add(const Duration(hours: 1))),
      isVisitCompleted: false,
      isVisitMissed: false,
    ));
  }
  return visits;
}

Future<void> _pump(WidgetTester tester, Size size,
    {bool showDueTiles = true}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme:
        ThemeData(fontFamily: 'Roboto', splashFactory: InkRipple.splashFactory),
    home: RepaintBoundary(
      key: _shot,
      child: Scaffold(
        backgroundColor: Colors.black26,
        body: PatientCalendarPopup(
          patientId: 1045503,
          patientName: 'Aaron Wang',
          mrn: '1045503',
          dueDate: DateTime.now().add(const Duration(days: 3)),
          showDueTiles: showDueTiles,
          loadVisits: _fakeVisits,
        ),
      ),
    ),
  ));
  await tester.pump();
}

Future<void> _save(WidgetTester tester, String name) async {
  final out = Platform.environment['SHOT_DIR'];
  if (out == null) return;
  await tester.runAsync(() async {
    final boundary =
        _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('opens on Month; Week and Day show each visit discipline',
      (tester) async {
    await _pump(tester, const Size(1400, 900));
    await _settle(tester);
    expect(find.text('Patient Calendar'), findsOneWidget);
    expect(find.text('Aaron Wang'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\((Jackie PTA|Maria OT)\)')),
        findsOneWidget);
    // Month first: the due date is picked and flagged.
    expect(find.text('Reassessment due on this day'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('PTA'), findsWidgets);
    await _save(tester, 'patient_calendar_month');

    // A day with visits fills the list with the Calendar tab's cards.
    await tester.tap(find.text('10:30 AM').first);
    await _settle(tester);
    await _save(tester, 'patient_calendar_month_day');

    await tester.tap(find.text('Week'));
    await _settle(tester);
    expect(find.text('PTA'), findsWidgets);
    expect(find.byTooltip('Refresh visits'), findsNothing);
    await _save(tester, 'patient_calendar_week');

    await tester.tap(find.text('Day'));
    await _settle(tester);
    await _save(tester, 'patient_calendar_day');
    expect(tester.takeException(), isNull);
  });

  testWidgets('due and closest visit boxes show by default', (tester) async {
    await _pump(tester, const Size(1400, 900));
    await _settle(tester);
    expect(find.text('Reassessment Due'), findsOneWidget);
    expect(find.text('Closest Scheduled Visit'), findsOneWidget);
  });

  testWidgets('Edit Frequencies hides the due and closest visit boxes',
      (tester) async {
    await _pump(tester, const Size(1400, 900), showDueTiles: false);
    await _settle(tester);
    expect(find.text('Aaron Wang'), findsOneWidget);
    expect(find.text('Reassessment Due'), findsNothing);
    expect(find.text('Closest Scheduled Visit'), findsNothing);
    // The date is still picked and flagged on the calendar.
    expect(find.text('Reassessment due on this day'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow day list cards do not overflow', (tester) async {
    await _pump(tester, const Size(1000, 640));
    await _settle(tester);
    // Short cells may only have room for "+N more": tap a day with visits.
    final visitDay = find.text('PTA').evaluate().isNotEmpty
        ? find.text('PTA').first
        : find.textContaining('+').first;
    await tester.tap(visitDay);
    await _settle(tester);
    expect(find.text('Physical Therapist Assistant'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _save(tester, 'patient_calendar_small');
  });
}
