import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

// 1x1 PNG.
final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==');

// NetworkImage creates its HTTP client once and keeps it for the whole run,
// so both tests share one fake: '/missing' answers 404, the rest the PNG
// once [_gate] opens.
Completer<void> _gate = Completer<void>();
HttpClient _client(SecurityContext? _) => _FakeClient();

void main() {
  testWidgets('shimmer while loading, then the photo fades in and the shimmer goes', (t) async {
    final gate = _gate = Completer<void>();
    await HttpOverrides.runZoned(() async {
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(body: Center(child: EmrAvatar(url: 'https://example.com/a.png', name: 'Mary Poppins')))));
      await t.pump();

      // Loading: shimmer circle visible, photo layer transparent.
      expect(find.byType(EmrImageShimmer), findsOneWidget);
      expect(t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, 0);

      // Bytes arrive and decode.
      await t.runAsync(() async {
        gate.complete();
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          final img = t.widget<Image>(find.byType(Image));
          final done = Completer<bool>();
          final stream = img.image.resolve(ImageConfiguration.empty);
          late ImageStreamListener l;
          l = ImageStreamListener((_, __) => done.complete(true), onError: (_, __) => done.complete(false));
          stream.addListener(l);
          if (await done.future.timeout(const Duration(milliseconds: 50), onTimeout: () => false)) {
            stream.removeListener(l);
            break;
          }
          stream.removeListener(l);
        }
      });
      await t.pump();
      expect(t.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, 1);
      expect(find.byType(EmrImageShimmer), findsOneWidget, reason: 'shimmer stays under the photo during the fade');

      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(EmrImageShimmer), findsNothing);
    }, createHttpClient: _client);
  });

  testWidgets('failed photo shows the initials', (t) async {
    await HttpOverrides.runZoned(() async {
      await t.pumpWidget(const MaterialApp(
          home: Scaffold(body: EmrAvatar(url: 'https://example.com/missing.png', name: 'Mary Poppins'))));
      for (var i = 0; i < 50 && find.text('MP').evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      expect(find.text('MP'), findsOneWidget);
      expect(find.byType(EmrImageShimmer), findsNothing);
    }, createHttpClient: _client);
  });
}

class _FakeClient extends Fake implements HttpClient {

  @override
  bool autoUncompress = true;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      url.path.contains('missing') ? _FakeRequest(Future.value(), 404) : _FakeRequest(_gate.future, 200);
}

class _FakeRequest extends Fake implements HttpClientRequest {
  _FakeRequest(this.gate, this.status);
  final Future<void> gate;
  final int status;
  @override
  HttpHeaders get headers => _FakeHeaders();
  @override
  Future<HttpClientResponse> close() async {
    await gate;
    return _FakeResponse(status);
  }
}

class _FakeHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _FakeResponse extends Fake implements HttpClientResponse {
  _FakeResponse(this.statusCode);
  @override
  final int statusCode;
  @override
  int get contentLength => _png.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  Future<E> drain<E>([E? futureValue]) async => futureValue as E;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.fromIterable([_png]).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}
