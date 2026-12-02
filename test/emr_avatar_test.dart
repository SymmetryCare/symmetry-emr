import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

void main() {
  testWidgets('no photo shows the initials', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: EmrAvatar(url: null, name: 'Mary Poppins'))));
    expect(find.text('MP'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a photo url renders an image', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: EmrAvatar(url: 'https://example.com/a.png', name: 'Mary Poppins'))));
    expect(find.byType(Image), findsOneWidget);
  });

  test('visit status colours', () {
    expect(emrVisitStatus(completed: true), EmrVisitStatus.completed);
    expect(emrVisitStatus(missed: true), EmrVisitStatus.missed);
    expect(emrVisitStatus(onWay: true), EmrVisitStatus.onTheWay);
    expect(emrVisitStatus(), EmrVisitStatus.scheduled);
  });
}
