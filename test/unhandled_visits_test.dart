import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/unhandled_visits_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/miss_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/reschedule_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/unhandled_visits_gate.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

final _t = ClinicTime.today();
String _day(int n, [int hour = 9]) =>
    ClinicTime.toWire(DateTime(_t.year, _t.month, _t.day + n, hour));

Map<String, dynamic> _visit(int id, String name, {int day = -1, Map<String, dynamic> extra = const {}}) => {
      'visitId': id,
      'patientId': id + 1000,
      'patientName': name,
      'visitTypeName': 'Physical Therapy Visit',
      'visiteDateTimeFrom': _day(day),
      'visitDateTimeTo': _day(day, 10),
      ...extra,
    };

/// The server's unhandled visits; starting one takes it off the list.
class _Server implements HttpClientAdapter {
  _Server(this.visits, {this.listStatus = 200, this.startWorks = true});
  final List<Map<String, dynamic>> visits;
  int listStatus;
  final bool startWorks;
  final asked = <Uri>[];
  final patches = <(String, Map<String, dynamic>)>[];

  int get listCalls => asked.where((u) => u.path.endsWith('/clinician/unhandled')).length;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? b, Future<void>? c) async {
    asked.add(o.uri);
    final path = o.uri.path;
    Object body = {'message': 'Cannot ${o.method} $path'};
    var code = 404;
    final byId = RegExp(r'/patient-visits/(\d+)$').firstMatch(path);
    if (path.endsWith('/clinician/unhandled')) {
      code = listStatus;
      body = code == 200 ? {'visits': visits} : {'message': 'no'};
    } else if (byId != null && o.method == 'GET') {
      final v = visits.firstWhere((v) => '${v['visitId']}' == byId[1]);
      code = 200;
      body = {
        'visitId': v['visitId'],
        'pt_id': v['patientId'],
        'visiteDateTimeFrom': v['visiteDateTimeFrom'],
        'visitDateTimeTo': v['visitDateTimeTo'],
        'patient': {'pt_first_name': 'Test', 'pt_last_name': 'Patient'},
      };
    } else if (byId != null && o.method == 'PATCH') {
      patches.add((path, Map<String, dynamic>.from(o.data as Map)));
      if (startWorks) {
        visits.removeWhere((v) => '${v['visitId']}' == byId[1]);
        code = 200;
        body = {'pt_id': 1, 'patient_form_id': 5};
      } else {
        code = 400;
        body = {'message': 'Not allowed'};
      }
    }
    return ResponseBody.fromString(jsonEncode(body), code,
        statusMessage: '',
        headers: {'content-type': ['application/json']});
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

int _underTaps = 0;

Future<void> _open(WidgetTester t, _Server server) async {
  _underTaps = 0;
  SharedPreferences.setMockInitialValues({'role': 'Clinician'});
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final onError = FlutterError.onError;
  FlutterError.onError = (d) {
    final text = d.toString();
    // The test font is wider than Fira Sans, so old popups overflow here only.
    if (text.contains('overflowed') || text.contains('google_fonts')) return;
    onError?.call(d);
  };
  addTearDown(() => FlutterError.onError = onError);
  await t.pumpWidget(ChangeNotifierProvider(
    create: (_) => EMRNavigationController(),
    child: MaterialApp(
      home: Builder(builder: (context) {
        Api(context);
        Api.dio.httpClientAdapter = server;
        return UnhandledVisitsGate(
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TextButton(onPressed: () => _underTaps++, child: const Text('EMR')),
            ),
          ),
        );
      }),
    ),
  ));
  await _settle(t);
}

/// Yes on View Start Visit (below the fold with the wide test font).
Future<void> _tapYes(WidgetTester t) async {
  await t.ensureVisible(find.text('Yes').last);
  await t.pump();
  await t.tap(find.text('Yes').last);
}

Finder _inRow(int id, String text) =>
    find.descendant(of: find.byKey(ValueKey('unhandled-visit-$id')), matching: find.text(text));

const _title = 'Visits Not Done';

void main() {
  group('the list', () {
    final today = DateTime(2027, 1, 2);
    List<int> ids(List<Map<String, dynamic>> rows) =>
        parseUnhandledVisits({'visits': rows}, today: today).map((v) => v.visitId).toList();
    Map<String, dynamic> row(int id, String from, [Map<String, dynamic> extra = const {}]) =>
        {'visitId': id, 'visiteDateTimeFrom': from, ...extra};

    test('only earlier days, oldest first, clinic time as sent', () {
      expect(
          ids([
            row(1, '2027-01-01T23:30:00.000Z'),
            row(2, '2027-01-02T00:00:00.000Z'), // today
            row(3, '2027-01-03T09:00:00.000Z'), // rescheduled to later
            row(4, '2026-12-30T09:00:00.000Z'),
          ]),
          [4, 1]);
    });

    test('a visit rescheduled earlier and not done again is kept', () {
      expect(ids([row(1, '2027-01-01T09:00:00.000Z', {'isRescheduled': true})]), [1]);
    });

    test('handled or unusable rows never block', () {
      expect(
          ids([
            row(1, '2027-01-01T09:00:00.000Z', {'onWay': true}),
            row(2, '2027-01-01T09:00:00.000Z', {'isVisitCompleted': true}),
            row(3, '2027-01-01T09:00:00.000Z', {'isVisitMissed': true}),
            row(0, '2027-01-01T09:00:00.000Z'),
            row(5, ''),
          ]),
          isEmpty);
      expect(parseUnhandledVisits(null), isEmpty);
      expect(parseUnhandledVisits({'message': 'x'}), isEmpty);
    });
  });

  testWidgets('no unhandled visits: no popup, EMR usable', (t) async {
    final server = _Server([]);
    await _open(t, server);
    expect(find.text(_title), findsNothing);
    await t.tap(find.text('EMR'));
    expect(_underTaps, 1);
    expect(server.asked.single.queryParameters['date'], ClinicTime.ymd());
  });

  testWidgets('popup covers the EMR and cannot be closed', (t) async {
    await _open(t, _Server([_visit(1, 'Patient A'), _visit(2, 'Patient B', day: -3)]));
    expect(find.text(_title), findsOneWidget);
    expect(find.text('2 visits left'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
    // Oldest first.
    expect(t.getTopLeft(find.text('Patient B')).dy, lessThan(t.getTopLeft(find.text('Patient A')).dy));

    await t.tapAt(t.getCenter(find.text('EMR'))); // outside the popup
    await t.binding.handlePopRoute(); // Back
    await _settle(t);
    expect(_underTaps, 0);
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('Start Late needs a reason, sends it, then the visit is gone', (t) async {
    final server = _Server([_visit(1, 'Patient A'), _visit(2, 'Patient B')]);
    await _open(t, server);
    await t.tap(_inRow(1, 'Start Late'));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('late-start-reason')), '   ');
    await t.tap(find.text('Continue'));
    await _settle(t);
    expect(find.text('Enter the reason for starting late.'), findsOneWidget);
    expect(server.patches, isEmpty);

    await t.enterText(find.byKey(const ValueKey('late-start-reason')), ' Car broke down ');
    await t.tap(find.text('Continue'));
    await _settle(t);
    expect(find.text('View Start Visit'), findsOneWidget);
    await _tapYes(t);
    await _settle(t);
    expect(server.patches.single.$1, endsWith('/patient-visits/1'));
    expect(server.patches.single.$2, {'onWay': true, 'lateStartReason': 'Car broke down'});
    expect(_inRow(1, 'Start Late'), findsNothing);
    expect(find.text('1 visit left'), findsOneWidget);
  });

  testWidgets('popup goes away when the last visit is handled', (t) async {
    await _open(t, _Server([_visit(1, 'Patient A')]));
    await t.tap(find.text('Start Late'));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('late-start-reason')), 'Car broke down');
    await t.tap(find.text('Continue'));
    await _settle(t);
    await _tapYes(t);
    await _settle(t);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('cancelling, or a start the server refuses, keeps the visit', (t) async {
    final server = _Server([_visit(1, 'Patient A')], startWorks: false);
    await _open(t, server);
    await t.tap(find.text('Start Late'));
    await _settle(t);
    await t.tap(find.text('Cancel'));
    await _settle(t);
    expect(server.patches, isEmpty);
    expect(find.text(_title), findsOneWidget);

    await t.tap(find.text('Start Late'));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('late-start-reason')), 'Car broke down');
    await t.tap(find.text('Continue'));
    await _settle(t);
    await _tapYes(t);
    await _settle(t);
    expect(find.textContaining('Not allowed'), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('Reschedule and Missed Visit open the usual popups', (t) async {
    await _open(t, _Server([_visit(1, 'Patient A')]));
    await t.tap(_inRow(1, 'Reschedule'));
    await _settle(t);
    expect(t.widget<RescheduleVisitTodaysVisit>(find.byType(RescheduleVisitTodaysVisit)).visitId, 1);
    Navigator.of(t.element(find.byType(RescheduleVisitTodaysVisit))).pop();
    await _settle(t);

    await t.tap(_inRow(1, 'Missed Visit'));
    await _settle(t);
    final form = t.widget<MissVisitFormPopup>(find.byType(MissVisitFormPopup));
    expect((form.visitId, form.ptId), (1, 1001));
    Navigator.of(t.element(find.byType(MissVisitFormPopup))).pop();
    await _settle(t);
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('server without the endpoint: EMR stays open, asked once', (t) async {
    final server = _Server([], listStatus: 404);
    await _open(t, server);
    await t.pump(const Duration(minutes: 5));
    await _settle(t);
    expect(find.text(_title), findsNothing);
    expect(server.listCalls, 1);
  });

  testWidgets('a failing server is tried 3 times, EMR stays open', (t) async {
    final server = _Server([_visit(1, 'Patient A')], listStatus: 500);
    await _open(t, server);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(minutes: 1));
      await _settle(t);
    }
    expect(find.text(_title), findsNothing);
    expect(server.listCalls, 3);
  });

  testWidgets('list fails to update: popup stays, Try Again works', (t) async {
    final server = _Server([_visit(1, 'Patient A')]);
    await _open(t, server);
    server.listStatus = 500;
    await t.tap(find.text('Start Late'));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('late-start-reason')), 'Car broke down');
    await t.tap(find.text('Continue'));
    await _settle(t);
    await _tapYes(t);
    await _settle(t);
    Navigator.of(t.element(find.text(_title)), rootNavigator: true).popUntil((r) => r.isFirst);
    await _settle(t);
    expect(find.text("Couldn't update this list."), findsOneWidget);
    server.listStatus = 200;
    await t.tap(find.text('Try Again'));
    await _settle(t);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('Log Out can be reached from the popup', (t) async {
    await _open(t, _Server([_visit(1, 'Patient A')]));
    await t.tap(find.text('Log Out'));
    await _settle(t);
    expect(find.text('Log out?'), findsOneWidget);
  });
}
