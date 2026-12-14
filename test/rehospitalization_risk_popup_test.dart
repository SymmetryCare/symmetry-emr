import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/rehospitalization_risk_rows.dart';

/// Set SHOT_DIR (and FLUTTER_SDK_DIR for icons) to save a PNG of each render.
final _shotDir = Platform.environment['SHOT_DIR'];

Future<void> _loadFonts() async {
  final fira = FontLoader(AppFont.family);
  for (final f in Directory('assets/fonts').listSync().whereType<File>()) {
    if (f.path.endsWith('.ttf')) fira.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await fira.load();
  final root = Platform.environment['FLUTTER_SDK_DIR'];
  if (root == null) return;
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)))).load();
  }
}

const _labels = [
  'Has had a hospital admission or emergency room visit in the last 6 months',
  'Has primary diagnosis of Stroke, Heart Failure, CHF, COPD, Cardiac, Diabetes',
  'Needs assistance with ADLs',
  'Has 10 or more medications',
  'Needs assistance with taking medications',
  'Needs assistance with respiratory treatments',
  'Has confusion or problems remembering or organizing',
  'Has learning barrier',
  'Lives alone',
  'Had a fall in the last year',
  'Has a skin ulcer',
];

final _shotKey = GlobalKey();

/// The popup's body layout: six factors on the left, the rest + score on the right.
Future<void> _pump(WidgetTester tester, Set<int> checked) async {
  tester.view.physicalSize = const Size(1350, 420);
  tester.view.devicePixelRatio = 1.5;
  addTearDown(tester.view.reset);
  Widget row(int i) => RehospRiskFactorRow(label: _labels[i], checked: checked.contains(i));
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: AppFont.family),
    home: RepaintBoundary(
      key: _shotKey,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: [for (var i = 0; i < 6; i++) row(i)])),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 6; i < _labels.length; i++) row(i),
                    Row(children: [
                      const Text('Score:'),
                      const SizedBox(width: 10),
                      RehospRiskScorePill(score: checked.length),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shotDir == null) return;
  await tester.runAsync(() async {
    final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('factors are coloured indicators, not checkboxes; 5+ is High risk', (tester) async {
    const checked = {1, 3, 4, 6, 7, 8, 9};
    await _pump(tester, checked);

    expect(find.byType(Checkbox), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(checked.length));
    expect(find.text('7'), findsOneWidget);
    expect(find.text('High risk'), findsOneWidget);

    // Nothing reacts to a tap.
    await tester.tap(find.text('Needs assistance with ADLs'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(checked.length));

    await _shot(tester, 'rehosp_high');
  });

  testWidgets('below 5 the score has no High risk label', (tester) async {
    await _pump(tester, {2, 8});
    expect(find.text('2'), findsOneWidget);
    expect(find.text('High risk'), findsNothing);
    await _shot(tester, 'rehosp_low');
  });
}
