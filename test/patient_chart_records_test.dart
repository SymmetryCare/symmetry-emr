import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_chart_records.dart';

void main() {
  test('lab result parses wall-clock times, nulls and units', () {
    final p = LabResultsPage.fromJson({
      'total': 2,
      'data': [
        {'id': 1, 'testName': 'HbA1c', 'panel': 'Diabetes', 'resultValue': '7.4', 'unit': '%', 'referenceRange': '4 - 5.6', 'flag': 'high', 'collectedAt': '2026-11-20T08:00:00.000Z', 'reportedAt': null, 'orderedBy': null, 'fileUrl': null},
        {'id': 2, 'testName': 'Glucose', 'resultValue': 'Negative', 'unit': '', 'flag': 'normal'},
      ],
    });
    expect(p.total, 2);
    final a = p.items[0];
    expect(a.resultText, '7.4 %');
    expect(a.collectedAt, DateTime(2026, 11, 20, 8, 0));
    expect(a.reportedAt, isNull);
    expect(a.orderedBy, isNull);
    expect(p.items[1].resultText, 'Negative');
    expect(p.items[1].panel, isNull);
  });

  test('medication status and null fields', () {
    final m = parseMedications({
      'data': [
        {'id': 1, 'name': 'Metformin', 'dose': '1000 mg', 'status': 'active', 'startDate': '2025-10-01T00:00:00.000Z', 'endDate': null},
        {'id': 2, 'name': 'Old', 'status': 'discontinued', 'endDate': '2026-01-05T00:00:00.000Z'},
      ],
    });
    expect(m[0].isActive, true);
    expect(m[0].startDate, DateTime(2025, 10, 1));
    expect(m[0].route, isNull);
    expect(m[1].isActive, false);
    expect(m[1].endDate, DateTime(2026, 1, 5));
  });

}
