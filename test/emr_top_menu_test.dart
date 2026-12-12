import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/router/emr_routes.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/emr_top_menu.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// A router-style page (the desktop) with a form pushed over it without a
/// page, as the EMR pushes OASIS forms.
Widget _app({String? viewOnlyReason}) => MaterialApp(
      home: Navigator(
        pages: <Page<void>>[
          MaterialPage<void>(child: _Desktop(viewOnlyReason: viewOnlyReason)),
        ],
        onDidRemovePage: (_) {},
      ),
    );

class _Desktop extends StatelessWidget {
  const _Desktop({this.viewOnlyReason});

  final String? viewOnlyReason;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: <Widget>[
            const Text('desktop'),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FormReadOnly(
                    reason: viewOnlyReason,
                    child: const Scaffold(
                      body: Column(
                        children: <Widget>[
                          SizedBox(height: 40, child: EmrFormTopMenu()),
                          Text('form'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('open form'),
            ),
          ],
        ),
      );
}

bool _selected(WidgetTester tester, String label) => tester
    .widget<CustomTitleButtonemr>(find.widgetWithText(CustomTitleButtonemr, label))
    .isSelected;

void main() {
  final Object owner = Object();
  final List<EmrPage> picked = <EmrPage>[];

  setUp(picked.clear);
  tearDown(() => EmrDesktopTabs.unregister(owner));

  testWidgets('no clinician desktop (QA / Coder): no tabs on the form',
      (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(find.byType(CustomTitleButtonemr), findsNothing);
  });

  testWidgets('form shows the four tabs, the page underneath highlighted',
      (tester) async {
    EmrDesktopTabs.register(owner, picked.add);
    EmrDesktopTabs.show(const EmrLocation(EmrPage.patients, <EmrOverlay>[EmrOverlay.patient]));
    await tester.pumpWidget(_app());
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();

    for (final String label in <String>['Dashboard', 'Calendar', 'Patients', 'Timesheet']) {
      expect(find.widgetWithText(CustomTitleButtonemr, label), findsOneWidget);
    }
    expect(_selected(tester, 'Patients'), isTrue);
    expect(_selected(tester, 'Dashboard'), isFalse);
  });

  testWidgets('a tab asks first: Stay keeps the form, Leave closes it and goes',
      (tester) async {
    EmrDesktopTabs.register(owner, picked.add);
    EmrDesktopTabs.show(const EmrLocation(EmrPage.dashboard));
    await tester.pumpWidget(_app());
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(CustomTitleButtonemr, 'Timesheet'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(picked, isEmpty);

    await tester.tap(find.widgetWithText(CustomTitleButtonemr, 'Timesheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('desktop'), findsOneWidget);
    expect(picked, <EmrPage>[EmrPage.timesheet]);
  });

  testWidgets('a view-only form leaves at once, without asking',
      (tester) async {
    EmrDesktopTabs.register(owner, picked.add);
    EmrDesktopTabs.show(const EmrLocation(EmrPage.dashboard));
    await tester.pumpWidget(_app(viewOnlyReason: 'This document is no longer Pending.'));
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(CustomTitleButtonemr, 'Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this form?'), findsNothing);
    expect(find.text('form'), findsNothing);
    expect(find.text('desktop'), findsOneWidget);
    expect(picked, <EmrPage>[EmrPage.calendar]);
  });

  testWidgets('browser Back / Forward under an open form closes the form',
      (tester) async {
    EmrDesktopTabs.register(owner, picked.add);
    EmrDesktopTabs.show(const EmrLocation(EmrPage.patients, <EmrOverlay>[EmrOverlay.patient]));
    await tester.pumpWidget(_app());
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);

    EmrDesktopTabs.show(const EmrLocation(EmrPage.patients));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(find.text('desktop'), findsOneWidget);
  });

  test('snapshot / restore puts the same chart back', () {
    final EMRNavigationController nav = EMRNavigationController();
    const EMRSelectedPatient patient = EMRSelectedPatient(
      patientId: 7,
      name: 'Aaron Wang',
      initials: 'AW',
      avatarBgValue: 0,
      avatarTextValue: 0,
      mrn: '1045503',
      episode: '',
      physician: '',
      diagnosis: '',
      insurance: '',
      authorization: '',
      status: '',
      chartId: 3,
      episodeId: 4,
    );
    nav.openPatientDetail(patient);
    nav.openPlanOfCare(patientName: 'Aaron Wang', careTeam: <String>['RN']);
    nav.openProtocol();
    final EmrNavSnapshot kept = nav.snapshot();

    nav.reset();
    expect(nav.isViewingPatientDetail, isFalse);
    expect(nav.selectedPatient, isNull);

    nav.restore(kept);
    expect(nav.isViewingPatientDetail, isTrue);
    expect(nav.selectedPatient?.patientId, 7);
    expect(nav.isViewingPlanOfCare, isTrue);
    expect(nav.pocPatientName, 'Aaron Wang');
    expect(nav.pocCareTeam, <String>['RN']);
    expect(nav.isViewingProtocol, isTrue);
    expect(nav.isViewingAlerts, isFalse);
  });
}
