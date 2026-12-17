import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/care_team_tags_row.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';

const _tags = ['RN', 'PT', 'OT', 'ST', 'HHA', 'COTA', 'MSW'];

Future<void> _pump(WidgetTester tester, double width, List<String> tags) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: width, child: Center(child: CareTeamTagsRow(tags: tags))),
        ),
      ),
    ));

void main() {
  test('visibleCount keeps room for the +N chip', () {
    int count(double max) => CareTeamTagsRow.visibleCount(
          tagWidths: [20, 20, 20, 20], moreWidth: (_) => 20, maxWidth: max, gap: 0);
    expect(count(80), 4); // all fit, no chip
    expect(count(79), 2); // 2 tags + chip = 60, 3 tags + chip = 80 > 79
    expect(count(40), 1);
    expect(count(10), 0);
  });

  testWidgets('all tags fit: no +N chip', (tester) async {
    await _pump(tester, 600, _tags);
    expect(find.byType(CareTeamTagEMR), findsNWidgets(_tags.length));
    expect(find.textContaining('+'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [206.2, 150.0, 90.0, 40.0]) {
    testWidgets('narrow $width: +N chip, no overflow', (tester) async {
      await _pump(tester, width, _tags);
      expect(tester.takeException(), isNull);
      final chip = find.textContaining(RegExp(r'^\+\d+$'));
      expect(chip, findsOneWidget);
      final hidden = int.parse((tester.widget<Text>(chip)).data!.substring(1));
      expect(find.byType(CareTeamTagEMR), findsNWidgets(_tags.length - hidden));
    });
  }

  testWidgets('tapping +N opens popup with every tag', (tester) async {
    await _pump(tester, 90, _tags);
    await tester.tap(find.textContaining(RegExp(r'^\+\d+$')));
    await tester.pumpAndSettle();
    expect(find.text('Care Team'), findsOneWidget);
    for (final t in _tags) {
      expect(find.text(t), findsWidgets);
    }
  });

  testWidgets('no tags: grey N/A', (tester) async {
    await _pump(tester, 200, const []);
    expect(find.byType(CareTeamTagEMR), findsOneWidget);
  });
}
