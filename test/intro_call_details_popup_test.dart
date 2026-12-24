// Patient Profile > Initial Contact > Intro Call Details: the RIS intro call
// transcript (docs/intro-call-transcript-backend-spec.md).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_initial_contact_data/intro_call_transcript_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/tab_screen/intro_call_details_popup.dart';

const _json = {
  'status': 'READY',
  'startedAt': '2026-12-18T22:05:00.000Z',
  'durationSeconds': 740,
  'staffName': 'Test Staff',
  'messages': [
    {'speaker': 'STAFF', 'speakerName': 'Test Staff', 'text': 'Is now a good time to talk?', 'spokenAt': '2026-12-18T22:05:04.000Z'},
    {'speaker': 'CONTACT', 'speakerName': 'Test Patient', 'text': 'Yes, I am home.', 'spokenAt': '2026-12-18T22:05:09.000Z'},
    {'speaker': 'CONTACT', 'speakerName': '', 'text': '   '},
  ],
};

final _boundary = GlobalKey();

Future<void> _open(WidgetTester tester, Future<IntroCallTranscriptData> Function() load) async {
  await tester.pumpWidget(RepaintBoundary(
    key: _boundary,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Fira_Sans', splashFactory: InkRipple.splashFactory),
      home: Scaffold(body: IntroCallDetailsPopup(load: load)),
    ),
  ));
  await tester.pump();
}

void main() {
  test('reads the response, skips blank lines, keeps real instants', () {
    final d = IntroCallTranscriptData.fromJson(_json);
    expect(d.status, IntroCallTranscriptStatus.ready);
    expect(d.messages, hasLength(2));
    expect(d.messages.first.isStaff, isTrue);
    expect(d.messages.last.isStaff, isFalse);
    expect(d.startedAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 18, 22, 5)), isTrue);
  });

  test('anything unreadable is "not recorded", never a crash', () {
    for (final body in [null, '', [], {}, {'status': 'READY'}, {'status': 'READY', 'messages': 'x'}, {'status': 'NEW'}]) {
      expect(IntroCallTranscriptData.fromJson(body).status, IntroCallTranscriptStatus.notRecorded);
    }
  });

  testWidgets('shows staff on the left and the patient on the right', (tester) async {
    await _open(tester, () async => IntroCallTranscriptData.fromJson(_json));
    final staff = find.text('Is now a good time to talk?');
    final patient = find.text('Yes, I am home.');
    expect(tester.getCenter(staff).dx, lessThan(tester.getCenter(patient).dx));
    expect(find.textContaining('12 min'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('shimmer while loading', (tester) async {
    await _open(tester, () => Completer<IntroCallTranscriptData>().future);
    expect(find.byKey(const ValueKey('intro-call-loading')), findsOneWidget);
  });

  testWidgets('no recorded call says so', (tester) async {
    await _open(tester, () async => IntroCallTranscriptData.none);
    expect(find.text('There is no intro call transcript for this patient.'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('still processing: Refresh loads it again', (tester) async {
    var calls = 0;
    await _open(tester, () async => IntroCallTranscriptData.fromJson(calls++ == 0 ? {'status': 'PROCESSING'} : _json));
    expect(find.text('Transcript in progress'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, I am home.'), findsOneWidget);
  });

  testWidgets('a failed request is an error with Try again, not "no transcript"', (tester) async {
    var calls = 0;
    final req = RequestOptions(path: '/x');
    await _open(tester, () async {
      if (calls++ == 0) {
        throw DioException(
          requestOptions: req,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: req, statusCode: 500),
        );
      }
      return IntroCallTranscriptData.fromJson(_json);
    });
    expect(find.text("Couldn't load the transcript"), findsOneWidget);
    expect(find.text('No transcript'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Yes, I am home.'), findsOneWidget);
  });

  testWidgets('a long call scrolls and fits a small window', (tester) async {
    tester.view.physicalSize = const Size(600, 380);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _open(
      tester,
      () async => IntroCallTranscriptData.fromJson({
        ..._json,
        'messages': [
          for (var i = 0; i < 200; i++) {'speaker': i.isEven ? 'STAFF' : 'CONTACT', 'text': 'Line $i ${'word ' * 30}'},
        ],
      }),
    );
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
    expect(find.textContaining('Line 0 '), findsNothing);
  });

  // SHOT_DIR=/some/dir flutter test … writes a picture of the popup.
  final shots = Platform.environment['SHOT_DIR'];
  testWidgets('screenshot', skip: shots == null, (tester) async {
    tester.view.physicalSize = const Size(800, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final loader = FontLoader('Fira_Sans');
      for (final f in Directory('.').listSync(recursive: true).whereType<File>()) {
        if (RegExp(r'FiraSans-(Regular|Medium|SemiBold|Bold)\.ttf$').hasMatch(f.path) && !f.path.contains('build/')) {
          loader.addFont(f.readAsBytes().then((b) => ByteData.view(b.buffer)));
        }
      }
      await loader.load();
    });
    for (final (name, json) in [('ready', _json as Object?), ('none', null)]) {
      await tester.pumpWidget(const SizedBox());
      await _open(tester, () async => IntroCallTranscriptData.fromJson(json));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image = await (_boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$shots/intro_call_$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
