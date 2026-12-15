import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/new_visit_request_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_documentation_view.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/authorization_status_table.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_delay_dialogs.dart';

// TEMP audit: on-screen font sizes of the dashboard card popups.
RequestVisitData _visit(int id, String name, String type, String note) =>
    RequestVisitData(
      visitId: id,
      ptId: id,
      mrn: 1045500 + id,
      patientName: name,
      patientImage: '',
      patientGenderId: 1,
      genderName: id.isEven ? 'Female' : 'Male',
      patientAge: 60 + id,
      primaryDiagnosisId: 1,
      primaryDiagnosisName: 'Peripheral Neuropathy',
      visitType: type,
      visitTimeframeFrom: '2026-12-10T09:00:00',
      visitTimeframeTo: '2026-12-12T17:00:00',
      requestType: id.isEven ? 'Coverage' : 'New Patient',
      isZone: 'Yes',
      zoneId: 1,
      zoneName: 'Zone 1',
      patientAddress: '1200 Wilshire Blvd, Los Angeles, CA 90017',
      distance: 3.2,
      visitNote: note,
      visitCharge: 150,
      visitList: const [],
    );

final _data = RequestVisitResponseData(todaysDate: '2026-12-09', visits: [
  _visit(1, 'Linda Ortiz', 'SOC', ''),
  _visit(2, 'Aaron Wang', 'Revisit', 'Patient asks to call before arriving.'),
  _visit(3, 'Daniel Murphy', 'Recert', ''),
  _visit(4, 'Arjun Kelly', 'Revisit', ''),
]);


double? _size(InlineSpan s) {
  if (s.style?.fontSize != null) return s.style!.fontSize;
  double? found;
  s.visitChildren((c) {
    if (c != s && c.style?.fontSize != null) {
      found = c.style!.fontSize;
      return false;
    }
    return true;
  });
  return found;
}

void _report(WidgetTester tester, String name) {
  final bySize = <String, Set<String>>{};
  for (final r in tester.allRenderObjects.whereType<RenderParagraph>()) {
    final t = r.text.toPlainText().replaceAll('\n', ' ').trim();
    if (t.isEmpty) continue;
    final fs = _size(r.text) ?? 14;
    final eff = r.textScaler.scale(fs);
    bySize.putIfAbsent(eff.toStringAsFixed(1), () => {}).add(t.length > 28 ? t.substring(0, 28) : t);
  }
  final keys = bySize.keys.toList()..sort((a, b) => double.parse(a).compareTo(double.parse(b)));
  // ignore: avoid_print
  print('AUDIT $name');
  for (final k in keys) {
    // ignore: avoid_print
    print('AUDIT   $k px: ${bySize[k]!.take(8).join(' | ')}');
  }
}

Future<void> _pump(WidgetTester tester, Widget child, {double w = 860, double h = 535}) async {
  tester.view.physicalSize = const Size(1366, 687);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final onError = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.toString().contains('overflowed')) return;
    onError?.call(d);
  };
  addTearDown(() => FlutterError.onError = onError);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: AppFont.family),
    home: Scaffold(body: Center(child: SizedBox(width: w, height: h, child: child))),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

SummaryVisit _sv(int id, String name) => SummaryVisit.fromJson({
      'visitId': id, 'patientId': id, 'patientName': name, 'mrn': id + 1000,
      'visitType': 'Skilled Nursing',
      'visitDateTimeFrom': '2026-12-10T09:00:00Z', 'visitDateTimeTo': '2026-12-10T11:00:00Z',
    });

final _shotKey = GlobalKey();
Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    // ignore: avoid_print
    print('SHOT $name ${base64Encode(bytes!.buffer.asUint8List())}');
  });
}

void main() {
  testWidgets('visit delayed', (tester) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: AppFont.family),
      builder: (context, child) => RepaintBoundary(key: _shotKey, child: child),
      home: (Scaffold(backgroundColor: Colors.black38, body: Builder(
        builder: (context) => TextButton(
          onPressed: () => askVisitDelayReason(context, requested: '12/15/2026 - 12/15/2026', approvedFor: '12/31/2026'),
          child: const Text('go'))))),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    _report(tester, 'VisitDelayed');
    expect(find.text('Visit Delayed'), findsOneWidget);
    await tester.tap(find.text('Approve & Create Order'));
    await tester.pump();
    expect(find.text('Explain why the visit is delayed.'), findsOneWidget);
    await _shot(tester, 'visit_delayed');
    expect(tester.takeException(), isNull);
  });

  testWidgets('new visit request', (tester) async {
    await _pump(tester, NewVisitRequestPopup(debugData: RequestVisitResponseData(todaysDate: '2026-12-09', visits: [
      _visit(1, 'Linda Ortiz', 'SOC', ''), _visit(2, 'Aaron Wang', 'Revisit', 'Call first.')])), w: 1366, h: 687);
    _report(tester, 'NewVisitRequest');
  });
  testWidgets('late doc', (tester) async {
    await _pump(tester, LateDocumentationView(
      onOpenPatient: (_) {}, onOpenForm: (_) {}, loadPendingVisits: (_) async => null, dueLabel: (_) => '2 days late',
      visits: [_sv(1, 'Case One'), _sv(2, 'Case Two')],
      patients: [AssignedPatientData(patientId: 1, dob: '1970-01-04', primaryDiagnosis: 'Diabetes', insurance: 'Medicare')],
    ));
    _report(tester, 'LateDocumentation');
  });
  testWidgets('auth', (tester) async {
    await _pump(tester, AuthorizationStatusTable(
      rows: [SummaryAuth(patientId: 1, patientName: 'Patient One', mrn: '1001', imgUrl: '', insurance: 'Medicare', status: 'not_submitted')],
      patients: const [],
      onOpenPatient: (_) {},
    ), h: 560);
    _report(tester, 'Authorization');
  });
}
