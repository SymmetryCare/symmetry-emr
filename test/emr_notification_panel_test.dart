
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/dashboard_notification_tab.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/emr_notification_panel.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';

NotificationData _n(int id, String type, String body, String at,
        {Map<String, dynamic>? data, String color = '', bool isRead = false, String title = ''}) =>
    NotificationData(
      notificationId: id,
      userId: 1,
      type: type,
      title: title,
      body: body,
      data: data,
      color: color,
      isRead: isRead,
      callId: 0,
      createdAt: at,
      updatedAt: at,
    );

/// The eight notifications of the design screenshot.
final _sample = [
  _n(8, 'approval', 'You have been approved to see patient Lucas Garcia on 8/9/2025 at 9am, please call patient to schedule.',
      '2022-04-25T12:24:00', data: {'patientName': 'Lucas Garcia'}),
  _n(7, 'oasis_correction',
      'There are only 2 more authorized visits left for Daniel Scott and no future visits scheduled. If you plan to continue to see this patient, please extend your frequency.',
      '2022-04-25T14:05:00', data: {'patientName': 'Daniel Scott'}),
  _n(6, 'rejected', 'You were not approved to see patient John Smith, please disregard request.', '2022-04-25T09:46:00',
      data: {'patientName': 'John Smith'}),
  _n(5, 'authorized', 'New authorization has been added for patient Maria Gonzalez.', '2022-04-25T16:49:00',
      data: {'patientName': 'Maria Gonzalez'}),
  _n(4, 'correction', 'Your OASIS SOC for James Hardy has been sent back for corrections.', '2022-04-25T14:05:00',
      data: {'patientName': 'James Hardy'}),
  _n(3, 'lupa_risk', 'Patient Sarah Connors is in danger of a LUPA for Ch 1 Ep 1 - Period 2.', '2022-04-25T14:05:00',
      data: {'patientName': 'Sarah Connors'}),
  _n(2, 'declined',
      'Tracy Winslow LVN has declined your visit request for patient Richard Miller for **4/10/2025.** The patient is now back on your schedule.',
      '2022-04-25T14:05:00', data: {'patientName': 'Richard Miller'}),
  _n(1, 'visit_request_received',
      'Sarah Grey RN has sent you a visit request for patient Wendy Adams for **all future visits.** Please accept or decline.',
      '2022-04-25T14:05:00', data: {'patientName': 'Wendy Adams', 'visitId': '501'}),
];

/// Wendy Adams's request (visit 501), still waiting for an answer.
final _pendingWendy = RequestVisitData(
  visitId: 501,
  ptId: 9,
  mrn: 1001,
  patientName: 'Wendy Adams',
  patientImage: '',
  patientGenderId: 2,
  genderName: 'Female',
  patientAge: 80,
  primaryDiagnosisId: 1,
  primaryDiagnosisName: 'Hypertension',
  visitType: 'Skilled Nursing Visit',
  visitTimeframeFrom: '09:00',
  visitTimeframeTo: '10:00',
  isZone: 'true',
  zoneId: 1,
  zoneName: 'Zone 1',
  patientAddress: '1 Main St',
  distance: 1,
  visitNote: '',
  visitCharge: 0,
  visitList: const [],
);

Future<void> _pump(WidgetTester tester,
    {VoidCallback? onClose, List<NotificationData>? notifications, List<RequestVisitData>? pending}) async {
  tester.view.physicalSize = const Size(700, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: AppFont.family),
    home: Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: Align(
        alignment: Alignment.topRight,
        child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: 560,
              height: 2300,
              child: Align(
                alignment: Alignment.topCenter,
                child: EMRNotificationPanel(
                  onClose: onClose ?? () {},
                  debugNotifications: notifications ?? _sample,
                  debugPendingRequests: pending ?? [_pendingWendy],
                ),
              ),
            ),
          ),
        ),
      ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rows show the design buttons, dates and bold names', (tester) async {
    await _pump(tester);

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Call Patient'), findsOneWidget);
    expect(find.text('Create Order'), findsOneWidget);
    expect(find.text('Patient Schedule'), findsNWidgets(2));
    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('My Schedule'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
    expect(find.text('April 25, 2022 | 12:24 PM'), findsOneWidget);

    // Patient name bold, ** ** markers bold and not shown.
    final rich = tester.widgetList<RichText>(find.byType(RichText)).map((r) => r.text).whereType<TextSpan>();
    final spans = <TextSpan>[];
    for (final root in rich) {
      root.visitChildren((s) {
        if (s is TextSpan && s.text != null) spans.add(s);
        return true;
      });
    }
    expect(spans.firstWhere((s) => s.text == 'Lucas Garcia').style?.fontWeight, FontWeight.w700);
    expect(spans.firstWhere((s) => s.text == 'all future visits.').style?.fontWeight, FontWeight.w700);
    expect(spans.any((s) => s.text!.contains('**')), isFalse);
  });

  testWidgets('Accept and Decline show only on a request still waiting for an answer', (tester) async {
    await _pump(tester, pending: const []);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('a "Visit Assigned" notice (already accepted) has no Accept or Decline', (tester) async {
    await _pump(tester, notifications: [
      _n(1, 'VISIT_REQUEST_RECEIVED', 'You have been assigned 1 visit for patient Scott White.', '2026-12-26T12:17:00',
          title: 'Visit Assigned', data: {'patientId': '7'}),
    ]);
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('unread rows offer Mark as read; the header offers Mark all as read', (tester) async {
    await _pump(tester, notifications: [
      _n(2, 'approval', 'Unread one.', '2022-04-25T12:24:00'),
      _n(1, 'approval', 'Read one.', '2022-04-25T12:20:00', isRead: true),
    ]);
    expect(find.text('Mark as read'), findsOneWidget);
    expect(find.text('Mark all as read'), findsOneWidget);
  });

  testWidgets('nothing unread: no read links', (tester) async {
    await _pump(tester, notifications: [_n(1, 'approval', 'Read one.', '2022-04-25T12:20:00', isRead: true)]);
    expect(find.text('Mark as read'), findsNothing);
    expect(find.text('Mark all as read'), findsNothing);
  });

  testWidgets('row X removes it; header X closes', (tester) async {
    var closed = false;
    await _pump(tester, onClose: () => closed = true);
    expect(find.text('Call Patient'), findsOneWidget);

    // Header X is the first close icon (24 px); the first row's X follows.
    final closes = find.byIcon(Icons.close);
    await tester.tap(closes.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Call Patient'), findsNothing);

    await tester.tap(closes.first);
    expect(closed, isTrue);
  });
}
