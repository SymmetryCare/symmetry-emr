import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/correction_row_urgency.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';

PhysicianOrderData _item({String? billing, String? note}) => PhysicianOrderData(
      patientFormId: 1,
      formType: 'Skilled Nursing Visit',
      formDate: '12/01/2026',
      status: 'needs_correction',
      billingUrgency: billing,
      patient: PhysicianOrderPatientData(
          ptId: 1, name: 'Aaron Wang', mrn: 1, chartNo: 1, fkPtPrimaryDiagnosis: 0),
      clinician: PhysicianOrderStaffData(
          staffId: 1, name: 'Jerry', imgurl: '', color: '#000', abbreviation: 'JP'),
      statusHistory: [
        if (note != null)
          PhysicianOrderStatusHistoryData(
            fromStatus: 'x',
            toStatus: 'needs_correction',
            note: note,
            changedBy: PhysicianOrderChangedByData(employeeId: 1, name: 'QA'),
            changedAt: '2026-12-01',
          ),
      ],
    );

void main() {
  test('a correction row is red only when needed for billing', () {
    expect(correctionRowUrgency(_item(billing: 'red')), BillingUrgency.red);
    expect(correctionRowUrgency(_item(billing: 'yellow')), isNull);
    expect(correctionRowUrgency(_item()), isNull);
    expect(correctionRowUrgency(_item(note: 'Fix vitals')), isNull);
  });
}
