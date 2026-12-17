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
  tester.view.physicalSize = const Size(1500, 600);
  tester.view.devicePixelRatio = 1.5;
  addTearDown(tester.view.reset);
  List<({String label, bool present})> rows(int from, int to) =>
      [for (var i = from; i < to; i++) (label: _labels[i], present: checked.contains(i))];
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: AppFont.family, splashFactory: InkRipple.splashFactory),
    home: RepaintBoundary(
      key: _shotKey,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('Score:'),
                const SizedBox(width: 10),
                RehospRiskScorePill(score: checked.length),
              ]),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: RehospRiskFactorTable(factors: rows(0, 6))),
                  const SizedBox(width: 24),
                  Expanded(child: RehospRiskFactorTable(factors: rows(6, _labels.length))),
                ],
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

  testWidgets('factors are a read-only Yes/No table; 5+ is High risk', (tester) async {
    const checked = {1, 3, 4, 6, 7, 8, 9};
    await _pump(tester, checked);

    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(Icon), findsNothing);
    expect(find.byType(InkWell), findsNothing);
    expect(find.text('Yes'), findsNWidgets(checked.length));
    expect(find.text('No'), findsNWidgets(_labels.length - checked.length));
    expect(find.text('Present'), findsNWidgets(2));
    expect(find.text('7'), findsOneWidget);
    expect(find.text('High risk'), findsOneWidget);

    // Nothing reacts to a tap.
    await tester.tap(find.text('Needs assistance with ADLs'));
    await tester.pumpAndSettle();
    expect(find.text('Yes'), findsNWidgets(checked.length));

    // Row text uses the app font, not a stray family.
    final label = tester.widget<Text>(find.text('Lives alone'));
    expect(label.style?.fontFamily, isNull); // inherits the theme's Fira_Sans
    await _shot(tester, 'rehosp_high');
  });

  testWidgets('below 5 the score has no High risk label', (tester) async {
    await _pump(tester, {2, 8});
    expect(find.text('2'), findsOneWidget);
    expect(find.text('High risk'), findsNothing);
    await _shot(tester, 'rehosp_low');
  });
}
