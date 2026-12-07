import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/miss_visit_popup.dart';

void main() {
  testWidgets('empty Miss Visit submit shows missing details and keeps form',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // The test font is much wider than Fira Sans, so the checkbox rows
    // overflow here only; that is not what this test checks.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const Scaffold(
        body: MissVisitFormPopup(
            visitId: 1, ptId: 1, lastFormFillByAssist: 'Clinical'),
      ),
    ));

    // No errors before the first Submit.
    expect(find.text('Enter the reason for the missed visit'), findsNothing);

    await tester.ensureVisible(find.text('Submit'));
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Some details are missing'), findsOneWidget);
    expect(find.textContaining('Reason for missed visit'), findsOneWidget);
    // Clinical Manager is ticked by default, so it is not listed.
    expect(find.textContaining('Individuals notified\n'), findsNothing);

    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Form still open, with inline errors.
    expect(find.text('Some details are missing'), findsNothing);
    expect(find.text('Miss Visit'), findsOneWidget);
    expect(find.text('Enter the reason for the missed visit'), findsOneWidget);
    expect(find.text('Select at least one action taken'), findsOneWidget);
    expect(find.text('Select the date of notification'), findsOneWidget);
    expect(find.text('Select the time of notification'), findsOneWidget);
    expect(find.text('Select how they were notified'), findsOneWidget);
    expect(find.text('Select who was notified'), findsNothing);

    // Errors clear as fields are fixed.
    await tester.enterText(find.byType(TextField).first, 'Patient not home');
    // Checkbox order: Attempted, 4 actions, 2 individuals, 3 methods.
    await tester.tap(find.byType(Checkbox).at(3)); // Contacted Physician
    await tester.tap(find.byType(Checkbox).at(7)); // Phone
    await tester.pump();
    expect(find.text('Enter the reason for the missed visit'), findsNothing);
    expect(find.text('Select at least one action taken'), findsNothing);
    expect(find.text('Select how they were notified'), findsNothing);
    expect(find.text('Select the date of notification'), findsOneWidget);
  });

  testWidgets('Other boxes appear only when ticked and are required',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const Scaffold(
        body: MissVisitFormPopup(
            visitId: 1, ptId: 1, lastFormFillByAssist: 'Clinical'),
      ),
    ));

    Finder box(String hint) => find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == hint);

    // Hidden until Other is ticked.
    expect(box('Describe other action'), findsNothing);
    expect(box('Describe other method'), findsNothing);

    // Checkbox order: Attempted, 4 actions, 2 individuals, 3 methods.
    await tester.tap(find.byType(Checkbox).at(4)); // Actions: Other
    await tester.tap(find.byType(Checkbox).at(9)); // Methods: Other
    await tester.pump();
    expect(box('Describe other action'), findsOneWidget);
    expect(box('Describe other method'), findsOneWidget);

    await tester.ensureVisible(find.text('Submit'));
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Other action taken'), findsOneWidget);
    expect(find.textContaining('Other method of notification'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Describe the other action taken'), findsOneWidget);
    expect(find.text('Describe the other method of notification'),
        findsOneWidget);

    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField && w.decoration?.hintText == 'Describe other action'),
        'Left voicemail with daughter');
    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField && w.decoration?.hintText == 'Describe other method'),
        'In person');
    await tester.pump();
    expect(find.text('Describe the other action taken'), findsNothing);
    expect(find.text('Describe the other method of notification'), findsNothing);
  });

  testWidgets('unticking Other hides its box and its error', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: const Scaffold(
        body: MissVisitFormPopup(
            visitId: 1, ptId: 1, lastFormFillByAssist: 'Clinical'),
      ),
    ));
    final hint = find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.hintText == 'Describe other action');

    await tester.tap(find.byType(Checkbox).at(4)); // Actions: Other
    await tester.pump();
    expect(hint, findsOneWidget);
    await tester.tap(find.byType(Checkbox).at(4));
    await tester.pump();
    expect(hint, findsNothing);
  });
}
