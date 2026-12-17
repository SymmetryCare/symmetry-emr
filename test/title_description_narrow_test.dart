import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';

/// A question title in a narrow fixed box (the RN SOC layouts use 72, 90 and
/// 118 px). Inline, the code and flag icons left the title Html ~8 px, and
/// flutter_html's 8 px body margin made its width negative: a layout crash
/// that then flooded the console with `!_debugDuringDeviceUpdate`.
Widget _app(double boxWidth, {List<String> flags = const ['*', 'P', '!']}) {
  return ScreenUtilInit(
    designSize: const Size(360, 690),
    builder: (_, __) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: boxWidth,
            child: TitleDescription(
              code: 'M1060',
              title: 'Height and Weight',
              flags: flags,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1440, 900);
    view.devicePixelRatio = 1;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  for (final width in [72.0, 90.0, 118.0]) {
    testWidgets('lays out without error in a $width px box', (tester) async {
      await tester.pumpWidget(_app(width));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('(M1060)'), findsOneWidget);
    });
  }

  testWidgets('wide box keeps code and title on one line', (tester) async {
    await tester.pumpWidget(_app(600, flags: const []));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.ancestor(of: find.text('(M1060)'), matching: find.byType(Row)),
      findsWidgets,
    );
  });
}
