import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

void main() {
  for (final size in const [Size(1440, 900), Size(1100, 700), Size(1920, 1080)]) {
    testWidgets('visit details skeleton $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var loading = true;
      late StateSetter set;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Column(children: [
            const SizedBox(height: 60),
            Expanded(child: StatefulBuilder(builder: (c, s) {
              set = s;
              return EmrLoadSwitch(
                loading: loading,
                skeleton: const EmrVisitDetailsShimmer(),
                builder: (_) => const Center(child: Text('loaded')),
              );
            })),
          ]),
        ),
      ));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(EmrVisitDetailsShimmer), findsOneWidget);
      expect(find.byType(EmrLoadingBar), findsOneWidget);
      set(() => loading = false);
      await t.pump(const Duration(seconds: 2));
      expect(find.text('loaded'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
