import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/company_identity/widgets/whitelabelling/success_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/manage_hr/manage_work_schedule/work_schedule/widgets/delete_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/error_popups/delete_success_popup.dart';

/// Set SHOT_DIR to save a PNG of each popup (used to review the redesign).
final _shotDir = Platform.environment['SHOT_DIR'];

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_SDK_DIR'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final f = File('$dir/Roboto-$w.ttf');
    if (f.existsSync()) roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await roboto.load();
  // The popups use the app's font, google_fonts' Fira Sans (regular face,
  // as main.dart sets on the theme). Serve the local
  // .ttf files as if they were bundled assets, so no network fetch is needed.
  GoogleFonts.config.allowRuntimeFetching = false;
  final fira = Platform.environment['FIRA_DIR'];
  if (fira != null) {
    final files = <String, File>{};
    for (final w in ['Regular']) {
      final f = [File('$fira/FiraSans-$w.ttf'), File('$fira/FiraSans_$w.ttf')].firstWhere(
        (f) => f.existsSync(),
        orElse: () => File(''),
      );
      if (f.path.isNotEmpty) files['fonts/FiraSans-$w.ttf'] = f;
    }
    final manifest = const StandardMessageCodec().encodeMessage(<Object?, Object?>{
      for (final k in files.keys) k: <Object?>[<Object?, Object?>{'asset': k}],
    });
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
      final key = Uri.decodeFull(utf8.decode(message!.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes)));
      if (key == 'AssetManifest.bin') return manifest;
      final f = files[key];
      return f == null ? null : ByteData.view(f.readAsBytesSync().buffer);
    });
  }
  final icons = File('$dir/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)))).load();
  }
}

final _shotKey = GlobalKey();

Future<void> _show(WidgetTester tester, Widget popup) async {
  tester.view.physicalSize = const Size(700, 640);
  tester.view.devicePixelRatio = 1.5;
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true, splashFactory: InkRipple.splashFactory),
    home: Scaffold(
      backgroundColor: const Color(0xFFF1F4F7),
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => RepaintBoundary(key: _shotKey, child: popup),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shotDir == null) return;
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('EMRSuccessPopup: green, guessed title, closes after 3 s', (tester) async {
    await _show(tester, const EMRSuccessPopup(title: 'Success', message: 'Visit Rescheduled Successfully.'));
    await _shot(tester, '1_success');
    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Visit rescheduled successfully.'), findsOneWidget);
    expect((tester.widget<Text>(find.text('Success'))).style!.fontFamily, 'FiraSans_regular');
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(EMRSuccessPopup), findsNothing);
  });

  testWidgets('EMRFailedPopup with a validation message is an amber warning', (tester) async {
    await _show(tester, const EMRFailedPopup(title: 'Failed', message: 'Please fill all required fields.'));
    await _shot(tester, '2_warning');
    expect(find.text('Check the details'), findsOneWidget);
    expect(find.text('Please fill all required fields.'), findsOneWidget);
  });

  testWidgets('EMRFailedPopup with a real failure stays open and hides server text', (tester) async {
    await _show(tester, const EMRFailedPopup(title: 'Failed', message: 'null value in column "pt_id" violates constraint'));
    await _shot(tester, '3_error');
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(EMRFailedPopup), findsOneWidget);
  });

  testWidgets('Start Visit failure title is kept', (tester) async {
    await _show(tester, const EMRFailedPopup(title: "Couldn't start visit", message: 'This visit has no form linked yet.'));
    expect(find.text("Couldn't start visit"), findsOneWidget);
  });

  testWidgets('AddSuccessPopup tidies Title Case and "Thank You"', (tester) async {
    await _show(tester, const AddSuccessPopup(message: 'Document Added Successfully\nThank You.'));
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Document added successfully.'), findsOneWidget);
  });

  testWidgets('DeletePopup for delete is red with Delete button', (tester) async {
    await _show(
      tester,
      DeletePopup(title: 'Delete Document', onCancel: () {}, onDelete: () {}),
    );
    await _shot(tester, '4_delete_confirm');
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('DeletePopup for Log Out becomes a proper log out confirm', (tester) async {
    await _show(
      tester,
      DeletePopup(
        title: 'Log Out',
        btnText: 'Log Out',
        text: 'Do you really want to log out?',
        onCancel: () {},
        onDelete: () {},
      ),
    );
    await _shot(tester, '5_logout_confirm');
    expect(find.text('Log out?'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('ActionNeededPopup (pause treatment) is amber with a blue action', (tester) async {
    await _show(
      tester,
      ActionNeededPopup(
        title: 'Pause Treatment',
        text: 'Are you sure you want to pause treatment',
        btnText: 'Yes',
        onCancel: () {},
        onDelete: () {},
      ),
    );
    await _shot(tester, '6_action_confirm');
    expect(find.text('Are you sure you want to pause treatment?'), findsOneWidget);
  });

  testWidgets('Under development popup is blue info and stays open', (tester) async {
    await _show(tester, const EMRUnderDevelopmentPopup());
    await _shot(tester, '7_coming_soon');
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(EMRUnderDevelopmentPopup), findsOneWidget);
  });

  testWidgets('DeleteSuccessPopup says Deleted', (tester) async {
    await _show(tester, const DeleteSuccessPopup());
    expect(find.text('Deleted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(DeleteSuccessPopup), findsNothing);
  });
}
