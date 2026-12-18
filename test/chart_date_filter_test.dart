import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_records_common.dart';

void main() {
  final now = DateTime(2026, 12, 18, 15, 30);

  test('Last 7 days includes today and 6 days back, whole days', () {
    final f = ChartDateFilter.lastDays(7, now: now);
    expect(f.label, 'Last 7 days');
    expect(f.contains(DateTime(2026, 12, 18, 23, 59)), isTrue);
    expect(f.contains(DateTime(2026, 12, 12, 0, 1)), isTrue);
    expect(f.contains(DateTime(2026, 12, 11, 23, 59)), isFalse);
    expect(f.contains(DateTime(2026, 12, 19)), isFalse);
    expect(f.contains(null), isFalse);
  });

  test('Custom range keeps both end days and shows US dates', () {
    final f = ChartDateFilter.custom(
        DateTimeRange(start: DateTime(2026, 12, 1, 9), end: DateTime(2026, 12, 5)));
    expect(f.label, '12/01/2026 – 12/05/2026');
    expect(f.contains(DateTime(2026, 12, 5, 22)), isTrue);
    expect(f.contains(DateTime(2026, 12, 1)), isTrue);
    expect(f.contains(DateTime(2026, 11, 30, 23)), isFalse);
  });

  test('Single-day custom range shows one date', () {
    final f = ChartDateFilter.custom(
        DateTimeRange(start: DateTime(2026, 12, 3), end: DateTime(2026, 12, 3)));
    expect(f.label, '12/03/2026');
  });
}
