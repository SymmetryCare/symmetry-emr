import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

void main() {
  for (final size in const [Size(800, 500), Size(420, 360)]) {
    testWidgets('chat skeleton fits a ${size.width}x${size.height} panel, then content fades in', (t) async {
      var loading = true;
      late StateSetter set;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox.fromSize(
              size: size,
              child: StatefulBuilder(builder: (c, s) {
                set = s;
                return EmrLoadSwitch(
                  loading: loading,
                  skeleton: const EmrChatShimmer(),
                  builder: (_) => const Center(child: Text('chat')),
                );
              }),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(EmrChatShimmer), findsOneWidget);
      expect(t.takeException(), isNull);
      set(() => loading = false);
      await t.pump(); // loading ends: the skeleton starts fading
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(); // the fade's end removes the skeleton on the next frame
      expect(find.text('chat'), findsOneWidget);
      expect(find.byType(EmrChatShimmer), findsNothing);
    });
  }

  testWidgets('a size-less photo fills its box while loading', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Center(child: SizedBox(width: 250, height: 200, child: EmrFadeInImage(url: 'https://example.com/x.png', circle: false, fit: BoxFit.contain))),
    ));
    await t.pump();
    expect(t.getSize(find.byType(EmrFadeInImage)), const Size(250, 200));
    expect(t.takeException(), isNull);
  });
}
