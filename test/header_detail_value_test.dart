import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/header_detail_value.dart';

const _long = 'Oxygen in use: no smoking or open flames within 10 feet; '
    'fall risk — use walker at all times; bleeding precautions.';

Widget _host(String value, double width) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: HeaderDetailValue(
              label: 'Special Precautions',
              value: value,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('cut-off value has a tooltip and opens the full text on tap', (tester) async {
    await tester.pumpWidget(_host(_long, 120));

    final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
    expect(tooltip.message, _long);

    await tester.tap(find.text(_long));
    await tester.pumpAndSettle();

    expect(find.byType(HeaderDetailFullTextPopup), findsOneWidget);
    expect(find.text('Special Precautions'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, _long), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(HeaderDetailFullTextPopup), findsNothing);
  });

  testWidgets('value that fits has no tooltip and no popup', (tester) async {
    await tester.pumpWidget(_host('None', 300));

    expect(find.byType(Tooltip), findsNothing);
    await tester.tap(find.text('None'));
    await tester.pumpAndSettle();
    expect(find.byType(HeaderDetailFullTextPopup), findsNothing);
  });
}
