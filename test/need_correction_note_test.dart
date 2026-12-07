import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/emr_note_flip.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/need_correction_popup.dart';

PhysicianOrderStatusHistoryData _h(String to, String? note, String at) =>
    PhysicianOrderStatusHistoryData(
      fromStatus: 'x',
      toStatus: to,
      note: note,
      changedBy: PhysicianOrderChangedByData(employeeId: 1, name: 'QA'),
      changedAt: at,
    );

PhysicianOrderData _item(List<PhysicianOrderStatusHistoryData> history) =>
    PhysicianOrderData(
      patientFormId: 1,
      formType: 'Skilled Nursing Visit',
      formDate: '12/01/2026',
      status: 'needs_correction',
      patient: PhysicianOrderPatientData(
          ptId: 1, name: 'Aaron Wang', mrn: 1, chartNo: 1, fkPtPrimaryDiagnosis: 0),
      clinician: PhysicianOrderStaffData(
          staffId: 1, name: 'Jerry', imgurl: '', color: '#000', abbreviation: 'JP'),
      statusHistory: history,
    );

void main() {
  test('correction note: newest note on a move into correction wins', () {
    final item = _item([
      _h('needs_correction', 'Old: fix vitals', '2026-12-01T10:00:00Z'),
      _h('needs_correction', 'Add wound measurements', '2026-12-03T10:00:00Z'),
      _h('submitted', 'Resubmitted', '2026-12-04T10:00:00Z'),
    ]);
    expect(correctionNote(item), 'Add wound measurements');
  });

  test('correction note falls back to newest note, else empty', () {
    expect(
        correctionNote(_item([
          _h('qa_review', 'Check frequency', '2026-12-02T10:00:00Z'),
          _h('qa_review', '  ', '2026-12-03T10:00:00Z'),
        ])),
        'Check frequency');
    expect(correctionNote(_item([_h('needs_correction', null, '')])), '');
  });

  testWidgets('row flips to the note and back', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Material(
        child: EmrNoteFlip(
          note: 'Add wound measurements',
          scale: 1,
          minHeight: 89,
          child: SizedBox(height: 89, child: Text('Aaron Wang')),
        ),
      ),
    ));
    await tester.tap(find.text('Aaron Wang'));
    await tester.pumpAndSettle();
    expect(find.text('Note :'), findsOneWidget);
    expect(find.text('Add wound measurements'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Aaron Wang'), findsOneWidget);
    expect(find.text('Note :'), findsNothing);
  });
}
