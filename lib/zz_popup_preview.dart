// TEMP preview harness (not part of the app): dashboard card popups with
// the real app font. Delete after checking.
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/new_visit_request_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/recert_reassessment_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_delay_dialogs.dart';

RequestVisitData _visit(int id, String name, String type, String note) =>
    RequestVisitData(
      visitId: id,
      ptId: id,
      mrn: 1045500 + id,
      patientName: name,
      patientImage: '',
      patientGenderId: 1,
      genderName: id.isEven ? 'Female' : 'Male',
      patientAge: 60 + id,
      primaryDiagnosisId: 1,
      primaryDiagnosisName: 'Peripheral Neuropathy',
      visitType: type,
      visitTimeframeFrom: '2026-12-10T09:00:00',
      visitTimeframeTo: '2026-12-12T17:00:00',
      requestType: id.isEven ? 'Coverage' : 'New Patient',
      isZone: 'Yes',
      zoneId: 1,
      zoneName: 'Zone 1',
      patientAddress: '1200 Wilshire Blvd, Los Angeles, CA 90017',
      distance: 3.2,
      visitNote: note,
      visitCharge: 150,
      visitList: const [],
    );

final _data = RequestVisitResponseData(todaysDate: '2026-12-09', visits: [
  _visit(1, 'Linda Ortiz', 'SOC', ''),
  _visit(2, 'Aaron Wang', 'Revisit', 'Patient asks to call before arriving.'),
  _visit(3, 'Daniel Murphy', 'Recert', ''),
  _visit(4, 'Arjun Kelly', 'Revisit', ''),
]);


void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: AppFont.family),
      home: const _Home(),
    ));

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final data = RequestVisitResponseData(todaysDate: '2026-12-09', visits: [
      _visit(1, 'Linda Ortiz', 'SOC', ''),
      _visit(2, 'Aaron Wang', 'Revisit', 'Patient asks to call before arriving.'),
      _visit(3, 'Daniel Murphy', 'Recert', ''),
    ]);
    Widget b(String label, VoidCallback onTap) =>
        Padding(padding: const EdgeInsets.all(6), child: ElevatedButton(onPressed: onTap, child: Text(label)));
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: Center(
        child: Wrap(children: [
          b('order', () => showDelayOrderCreated(context, patientFormId: 1, patientId: 1)),
          b('delay', () => askVisitDelayReason(context, requested: '12/15/2026 - 12/15/2026', approvedFor: '12/31/2026')),
          b('nvr', () => showEmrCardDialog(context: context, builder: (_) => NewVisitRequestPopup(debugData: data))),
          b('recert', () => showEmrCardDialog(context: context, builder: (_) => const RecertPopup(visitId: 1))),
        ]),
      ),
    );
  }
}
