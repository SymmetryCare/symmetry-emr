// Patient chart 4.4: Intro Call Details shows only once the intro call is
// complete (RIS Initial Contact > "Intro Call Complete").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/tab_screen/intro_call_details_button.dart';

Future<List<int>> _pump(WidgetTester tester, {required bool complete}) async {
  final taps = <int>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: IntroCallDetailsButton(introCallComplete: complete, onPressed: () => taps.add(1)),
    ),
  ));
  return taps;
}

final _button = find.byKey(const ValueKey('intro-call-details'));

void main() {
  testWidgets('intro call complete: Intro Call Details shows and opens', (tester) async {
    final taps = await _pump(tester, complete: true);
    expect(_button, findsOneWidget);
    expect(find.text('Intro Call Details'), findsOneWidget);
    expect(find.text('Edit Intro Call Details'), findsNothing);
    await tester.tap(_button);
    expect(taps, [1]);
  });

  testWidgets('intro call not complete: no Intro Call Details', (tester) async {
    await _pump(tester, complete: false);
    expect(_button, findsNothing);
    expect(find.text('Intro Call Details'), findsNothing);
  });
}
