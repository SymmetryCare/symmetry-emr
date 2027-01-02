import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recreate_reassessment_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/recert_reassessment_popup.dart';

final t0 = ClinicTime.today();
String day(int n, [int h = 9]) => ClinicTime.toWire(DateTime(t0.year, t0.month, t0.day + n, h));
String us(int n) { final d = DateTime(t0.year, t0.month, t0.day + n); return '${'${d.month}'.padLeft(2, '0')}/${'${d.day}'.padLeft(2, '0')}/${d.year}'; }

class Server implements HttpClientAdapter {
  Server({required this.ptVisitDay, this.newBackend = true, this.visitDone = false});
  int ptVisitDay; final bool newBackend, visitDone; bool decided = false;
  final posts = <String>[];
  @override void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? b, Future<void>? c) async {
    final p = o.uri.path; Object body = {'message': 'no'}; var code = 404;
    void ok(Object x) { body = x; code = 200; }
    if (o.method == 'POST') posts.add('$p ${jsonEncode(o.data)}');
    if (p.endsWith('/dashboard-summary')) {
      ok({'counts': {}, 'recerts': decided ? [] : [{
        'visitId': 501, 'patientId': 7, 'patientName': 'Test Patient', 'mrn': 1, 'visitType': visitDone ? 'Evaluation' : 'Physical Therapy Discharge Visit Note', 'needsDecision': true,
        'visitDateTimeFrom': day(ptVisitDay), 'visitDateTimeTo': day(ptVisitDay, 10),
        'episodeTo': day(12), 'recertWindowFrom': day(8), 'recertWindowTo': day(12)}]});
    } else if (p.contains('/calendar-by-patient/')) {
      ok({'visits': visitDone ? [] : [{'visitId': 501, 'pt_id': 7, 'typeOfVisitName': 'Physical Therapy Discharge Visit Note',
        'visiteDateTimeFrom': day(ptVisitDay), 'visitDateTimeTo': day(ptVisitDay, 10), 'employeeType': {'abbreviation': 'PT', 'employeeType': 'Physical Therapist'}}]});
    } else if (p.contains('/clinician/calendar/') || p.contains('/team-reassessments/')) { ok({'visits': []});
    } else if (p.endsWith('/501/recert')) { decided = true;
      ok(newBackend ? {'message': 'Saved', 'recertOasis': {'visitId': 501, 'discipline': 'PT', 'date': day(ptVisitDay), 'converted': true},
        'visitChanges': [{'visitId': 501, 'discipline': 'PT', 'date': day(ptVisitDay), 'newVisitType': 'OASIS PT Recert'},
                         {'visitId': 502, 'discipline': 'OT', 'date': day(9), 'newVisitType': 'Occupational Therapy Reassessment'}]} : {'message': 'Saved'});
    } else if (p.endsWith('/patient/7/discharge')) { decided = true;
      ok({'message': 'Saved', 'visitChanges': [{'visitId': 501, 'discipline': 'PT', 'date': day(ptVisitDay), 'newVisitType': 'OASIS PT Discharge'},
                                               {'visitId': 503, 'discipline': 'RN', 'date': day(9), 'newVisitType': 'Skilled Nursing Discharge Visit Note'}]});
    }
    return ResponseBody.fromString(jsonEncode(body), code, headers: {'content-type': ['application/json']});
  }
}

Future<void> settle(WidgetTester t) async { for (var i = 0; i < 10; i++) { await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15))); await t.pump(const Duration(milliseconds: 100)); } }

Future<void> open(WidgetTester t, Server s) async {
  SharedPreferences.setMockInitialValues({'employeeId': 11});
  t.view.physicalSize = const Size(1400, 860); t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize); addTearDown(t.view.resetDevicePixelRatio);
  final old = FlutterError.onError;
  FlutterError.onError = (d) { final x = d.toString(); if (x.contains('overflowed') || x.contains('google_fonts')) return; old?.call(d); };
  addTearDown(() => FlutterError.onError = old);
  await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Fira_Sans'), home: Scaffold(body: Builder(builder: (c) {
    Api(c); Api.dio.httpClientAdapter = s;
    return TextButton(onPressed: () => showDialog<void>(context: c, builder: (_) => const RecertReassessmentPopup()), child: const Text('open'));
  }))));
  await t.tap(find.text('open')); await settle(t);
}

void main() {
  testWidgets('1 undecided patient whose last visit is a discharge is listed', (t) async {
    await open(t, Server(ptVisitDay: 10));
    expect(find.text('Test Patient'), findsOneWidget); expect(find.text('Recert'), findsOneWidget); expect(find.text('Discharge'), findsOneWidget);
   
  });
  testWidgets('2 Recert with a visit in the window: saved, new types shown, row gone', (t) async {
    final s = Server(ptVisitDay: 10); await open(t, s);
    await t.tap(find.text('Recert')); await settle(t);
    await t.enterText(find.byType(TextField), 'Gait training continues'); await t.tap(find.text('Save')); await settle(t);
    expect(s.posts.where((p) => p.contains('/501/recert')), hasLength(1));
    expect(find.textContaining('PT visit on ${us(10)} is now the Recert OASIS'), findsOneWidget);
    expect(find.textContaining('OT visit on ${us(9)} is now Occupational Therapy Reassessment'), findsOneWidget);
    expect(find.text('Test Patient'), findsNothing);
  });
  testWidgets('3 Recert with no visit in the window: nothing sent, prompt, stays listed', (t) async {
    final s = Server(ptVisitDay: 5); await open(t, s);
    await t.tap(find.text('Recert')); await settle(t);
    await t.enterText(find.byType(TextField), 'Gait training continues'); await t.tap(find.text('Save')); await settle(t);
   
    expect(s.posts.where((p) => p.contains('/recert')), isEmpty);
    expect(find.text('No Visit in the Recert Window'), findsOneWidget); expect(find.text('Review Schedule'), findsOneWidget); expect(find.text('Physician Order'), findsOneWidget);
    expect(find.text('Test Patient'), findsOneWidget);
  });
  testWidgets('4 Recert on a server that does not send the new fields', (t) async {
    final s = Server(ptVisitDay: 10, newBackend: false); await open(t, s);
    await t.tap(find.text('Recert')); await settle(t);
    await t.enterText(find.byType(TextField), 'Need'); await t.tap(find.text('Save')); await settle(t);
    expect(find.textContaining('marked for recertification'), findsOneWidget); expect(find.textContaining('is now'), findsNothing);
  });
  testWidgets('5 Discharge sends the visit id and lists swapped discharge forms', (t) async {
    final s = Server(ptVisitDay: 10); await open(t, s);
    await t.tap(find.text('Discharge')); await settle(t);
    await t.tap(find.descendant(of: find.byType(DischargePopup), matching: find.byIcon(Icons.date_range_outlined))); await settle(t);
    await t.tap(find.text('${DateTime(t0.year, t0.month, t0.day + 10).day}').last);
    await settle(t);
    await t.tap(find.text('Confirm')); await settle(t);
    expect(s.posts.single, contains('"visitId":501'));
    expect(find.textContaining('PT visit on ${us(10)} is now OASIS PT Discharge'), findsOneWidget);
    expect(find.textContaining('RN visit on ${us(9)} is now Skilled Nursing Discharge Visit Note'), findsOneWidget);
    expect(find.text('Test Patient'), findsNothing);
  });
  testWidgets('6 no visit left: listed, Recert asks for a visit, nothing sent', (t) async {
    final s = Server(ptVisitDay: -20, visitDone: true); await open(t, s);
    expect(find.text('Test Patient'), findsOneWidget);
    await t.tap(find.text('Recert')); await settle(t);
    await t.enterText(find.byType(TextField), 'Need'); await t.tap(find.text('Save')); await settle(t);
    expect(s.posts, isEmpty); expect(find.text('No Visit in the Recert Window'), findsOneWidget);
  });
  testWidgets('7 a discharge date after the episode end cannot be picked', (t) async {
    final s = Server(ptVisitDay: 10); await open(t, s);
    await t.tap(find.text('Discharge')); await settle(t);
    await t.tap(find.descendant(of: find.byType(DischargePopup), matching: find.byIcon(Icons.date_range_outlined))); await settle(t);
    final picker = t.widget<CalendarDatePicker>(find.byType(CalendarDatePicker));
    expect(picker.lastDate, DateTime(t0.year, t0.month, t0.day + 12));
  });
}
