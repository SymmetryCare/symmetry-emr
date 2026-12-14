import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/visit_timeline_screen.dart';

FormEMRData _row(int id, String createdAt) => FormEMRData(
      patientFormId: id,
      formId: 1,
      formName: 'Form $id',
      patientId: 1,
      chartId: 1,
      episodeId: 1,
      schedulerId: 1,
      status: '',
      createdAt: createdAt,
      updatedAt: createdAt,
      assignedTo: const [],
      statusHistory: const [],
    );

void main() {
  test('earliest date first, ties keep API order, bad dates last', () {
    final rows = [
      _row(1, '2026-12-10T09:00:00Z'),
      _row(2, 'not a date'),
      _row(3, '2026-11-02T15:30:00Z'),
      _row(4, '2026-12-10T09:00:00Z'),
      _row(5, '2026-11-20T08:00:00Z'),
    ];
    final ids = visitTimelineEarliestFirst(rows).map((r) => r.patientFormId);
    expect(ids, [3, 5, 1, 4, 2]);
  });

  test('same-day rows ordered by time', () {
    final rows = [_row(1, '2026-12-01T16:00:00Z'), _row(2, '2026-12-01T08:00:00Z')];
    expect(visitTimelineEarliestFirst(rows).map((r) => r.patientFormId), [2, 1]);
  });
}
