import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: SizedBox(width: 1200, child: child)));

void main() {
  test('labels drop the required star and trailing colon', () {
    expect(emrInfoLabel('First Name*'), 'First Name');
    expect(emrInfoLabel('Zip: '), 'Zip');
    expect(emrInfoLabel('Suite/Apt#'), 'Suite/Apt#');
  });

  testWidgets('text, empty and yes/no values render as plain text', (tester) async {
    await tester.pumpWidget(_host(const EmrInfoGrid(items: [
      EmrInfoItem.text('City*', 'Davis'),
      EmrInfoItem.text('Fax Number', '  '),
      EmrInfoItem.yesNo('Intro Call Complete', true),
      EmrInfoItem.yesNo('Consents Needed', false),
    ])));

    expect(find.text('City'), findsOneWidget);
    expect(find.text('Davis'), findsOneWidget);
    expect(find.text('N/A'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
    // Nothing that looks editable.
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(Radio<String>), findsNothing);
  });

  testWidgets('a controller value shows once the tab fills it', (tester) async {
    final c = TextEditingController();
    await tester.pumpWidget(_host(EmrInfoGrid(items: [EmrInfoItem.field('NPI Number', c)])));
    expect(find.text('N/A'), findsOneWidget);

    c.text = '1234567893';
    await tester.pump();
    expect(find.text('1234567893'), findsOneWidget);
  });

  testWidgets('items fill columns top to bottom', (tester) async {
    await tester.pumpWidget(_host(const EmrInfoGrid(columns: 2, items: [
      EmrInfoItem.text('A', '1'),
      EmrInfoItem.text('B', '2'),
      EmrInfoItem.text('C', '3'),
    ])));
    final a = tester.getTopLeft(find.text('A'));
    final b = tester.getTopLeft(find.text('B'));
    final c = tester.getTopLeft(find.text('C'));
    expect(b.dx, a.dx); // A and B share the first column
    expect(b.dy, greaterThan(a.dy));
    expect(c.dx, greaterThan(a.dx)); // C starts the second column
  });
}
