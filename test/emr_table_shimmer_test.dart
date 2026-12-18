import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

void main() {
  // Lab Results / Medications show the table skeleton inside a scroll view.
  testWidgets('table skeleton inside a scroll view lays out (no unbounded height)', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            Text('Lab Results'),
            EmrTableShimmer(rows: 6, columns: 6, header: true),
          ]),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
    // 6 rows of 72 + 12 padding, plus the header strip.
    expect(t.getSize(find.byType(EmrTableShimmer)).height, greaterThan(6 * 84));
  });

  testWidgets('table skeleton in a short bounded box is clipped, no overflow', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          SizedBox(height: 200, child: EmrTableShimmer(rows: 8, columns: 4, header: false)),
        ]),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
    expect(t.getSize(find.byType(EmrTableShimmer)).height, 200);
  });

  testWidgets('table skeleton in an Expanded fills it', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          Expanded(child: EmrTableShimmer(rows: 3, columns: 2)),
        ]),
      ),
    ));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
  });
}
