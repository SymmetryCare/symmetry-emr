import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/visit_details_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_quiet_refresh.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/schedule_visit_details.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// One visit whose type the server changes while its screen is open.
class _Server implements HttpClientAdapter {
  String type = 'Skilled Nursing Discharge Visit Note';
  bool down = false;
  int detailLoads = 0;
  final patches = <Object?>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<List<int>>? b, Future<void>? c) async {
    Object body = {'message': 'no'};
    var code = 404;
    final path = o.uri.path;
    if (path.endsWith('recert-window-decision')) {
      body = {'message': 'No visit in the recert window.'};
      code = 409;
    } else if (o.method == 'PATCH') {
      patches.add(o.data);
      body = {'visitId': 5, 'pt_id': 7, 'patient_form_id': 9};
      code = 200;
    } else if (!down && RegExp(r'/5$|/5/').hasMatch(path) && !path.contains('alert')) {
      detailLoads++;
      body = {
        'patient': {'ptId': 7, 'name': 'Test Patient', 'address': ''},
        'visit': {
          'visitId': 5,
          'visitTypeName': type,
          'visitDateFrom': '2027-01-28T09:00:00.000Z',
          'visitDateTo': '2027-01-28T10:00:00.000Z',
        },
        'episode': {'episodeId': 1, 'episodeFrom': '', 'episodeTo': ''},
        'clinicians': [
          {'employeeId': 1, 'name': 'Test Nurse', 'employeeTypeAbbreviation': 'RN', 'employeeTypeColor': '#50B5E5'}
        ],
        'alerts': {'visitAlerts': [], 'patientAlerts': []},
      };
      code = 200;
    }
    return ResponseBody.fromString(jsonEncode(body), code,
        headers: {'content-type': ['application/json']});
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pump(WidgetTester t, _Server server, Widget screen) async {
  SharedPreferences.setMockInitialValues({'role': 'Clinical'});
  t.view.physicalSize = const Size(1600, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    final x = d.toString();
    // Test-only: fallback font widths, and no Google Maps in a test page.
    if (x.contains('overflowed') || x.contains('google_fonts') || x.contains('maps')) return;
    old?.call(d);
  };
  addTearDown(() => FlutterError.onError = old);
  await t.pumpWidget(ChangeNotifierProvider(
    create: (_) => EMRNavigationController(),
    child: MaterialApp(home: Scaffold(body: Builder(builder: (c) {
      Api(c);
      Api.dio.httpClientAdapter = server;
      return Column(children: [Expanded(child: screen)]);
    }))),
  ));
  await _settle(t);
}

void main() {
  for (final (name, screen) in [
    ('calendar', const VisitDetailsScreen(visitId: 5)),
    ('dashboard', const ScheduleVisitDetails(visitId: 5)),
  ]) {
    testWidgets('$name Visit Details shows a type the server swapped', (t) async {
      final server = _Server();
      await _pump(t, server, screen);
      expect(find.text('Skilled Nursing Discharge Visit Note'), findsOneWidget);

      // Another visit moved in this app: the Discharge OASIS comes to this one.
      server.type = 'OASIS RN Discharge';
      EmrDataVersion.bump();
      EmrDataVersion.bump();
      final before = server.detailLoads;
      await _settle(t);
      expect(find.text('OASIS RN Discharge'), findsOneWidget);
      expect(server.detailLoads, before + 1, reason: 'two saves, one reload');

      // Swapped back by someone else: seen at the next check.
      server.type = 'Skilled Nursing Discharge Visit Note';
      await t.pump(EmrQuietRefresh.quietRefreshEvery);
      await _settle(t);
      expect(find.text('Skilled Nursing Discharge Visit Note'), findsOneWidget);

      // A failed check keeps what is on screen.
      server.down = true;
      await t.pump(EmrQuietRefresh.quietRefreshEvery);
      await _settle(t);
      expect(find.text('Skilled Nursing Discharge Visit Note'), findsOneWidget);

      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Start Visit sends the NOM/NOC answer, never an empty one', (t) async {
    final server = _Server();
    late BuildContext context;
    await _pump(t, server, Builder(builder: (c) {
      context = c;
      return const SizedBox();
    }));
    await t.runAsync(() async {
      await patchStartVisit(context: context, visitId: 5, onWay: true, isLastVisit: true, visitTypeData: '');
      await patchStartVisit(context: context, visitId: 5, onWay: true, isLastVisit: true, visitTypeData: 'DISCHARGE');
      await patchStartVisit(context: context, visitId: 5, onWay: true, isLastVisit: false, visitTypeData: 'DISCHARGE');
    });
    expect(server.patches, [
      {'onWay': true},
      {'onWay': true, 'episodeEndType': 'DISCHARGE'},
      {'onWay': true},
    ]);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a refused old recert question shows the whole message', (t) async {
    late BuildContext context;
    await _pump(t, _Server(), Builder(builder: (c) {
      context = c;
      return const SizedBox();
    }));
    final result = await t.runAsync(
        () => patchRecertVisit(context: context, id: 5, decision: 'yes'));
    expect(result!.success, isFalse);
    expect(result.message, 'No visit in the recert window.');
    await t.pump(const Duration(seconds: 1));
  });

  test('visitTypeLabel', () {
    expect(visitTypeLabel('', 'RN'), 'RN Visit Note');
    expect(visitTypeLabel('Regular Visit', 'RN'), 'RN: Regular Visit');
    expect(visitTypeLabel('OASIS RN Discharge', 'RN'), 'OASIS RN Discharge');
    expect(visitTypeLabel('Physical Therapy Reassessment', 'PT'), 'Physical Therapy Reassessment');
    expect(visitTypeLabel('Regular Visit', 'Therapist'), 'Regular Visit');
  });
}
