import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';

/// Needs Correction rows are red only when needed for billing: the red band
/// of the billing deadline (Establishment's timely billing settings). A
/// yellow band, or a correction note, is not highlighted.
BillingUrgency? correctionRowUrgency(PhysicianOrderData item) =>
    BillingUrgency.parse(item.billingUrgency) == BillingUrgency.red ? BillingUrgency.red : null;
