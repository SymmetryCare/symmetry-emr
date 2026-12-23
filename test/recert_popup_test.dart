import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/recert_reassessment_popup.dart';

/// --dart-define=SHOT=true prints the render as a base64 PNG line.
const _shot = bool.fromEnvironment('SHOT');
final _shotKey = GlobalKey();

void main() {
  testWidgets('Mark As Recert uses the app popup text box', (tester) async {
    tester.view.physicalSize = const Size(700, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: AppFont.family),
      home: RepaintBoundary(
        key: _shotKey,
        child: const ColoredBox(
          color: Color(0xFF8A8A8A),
          child: Center(child: RecertPopup(visitId: 1)),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byKey(const ValueKey('recert-skilled-need')));
    final deco = field.decoration!;
    expect(field.maxLines, 1);
    // The app's popup box (Reject / Missed Visit): 6 px corners, 12 px text.
    expect((deco.enabledBorder! as OutlineInputBorder).borderRadius, BorderRadius.circular(6));
    expect(field.style!.fontSize, 12);
    // One line.
    final h = tester.getSize(find.byType(TextField)).height;
    expect(h, greaterThan(28));
    expect(h, lessThan(50));

    await tester.enterText(find.byType(TextField), 'asad');
    await tester.pump();

    if (_shot) {
      await tester.runAsync(() async {
        final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        // ignore: avoid_print
        print('SHOT:${base64Encode(bytes!.buffer.asUint8List())}');
      });
    }

    // Empty → the inline message, no API call.
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter the skilled need for recertification.'), findsOneWidget);
  });

  testWidgets('no visit in the window: Save stops, nothing is sent, need kept',
      (tester) async {
    RecertSaved? closed;
    String? checked;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: AppFont.family),
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () async {
              closed = await showDialog<RecertSaved>(
                context: context,
                builder: (_) => RecertPopup(
                  visitId: 1,
                  initialNeed: 'Wound care teaching',
                  beforeSave: (need) async {
                    checked = need;
                    return false; // the schedule has no visit in the window
                  },
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // Starts from the need typed last time.
    expect(find.text('Wound care teaching'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(checked, 'Wound care teaching');
    expect(closed, isNotNull);
    expect(closed!.saved, isFalse);
    expect(closed!.skilledNeed, 'Wound care teaching');
    expect(find.byType(RecertPopup), findsNothing);
  });
}
