import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_activities_permitted/poc_activities_permitted.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_advance_directives/poc_advance_directives.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_diagnosis/poc_diagnosis.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_discharge_planning/poc_discharge_planning.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_dme_supplies/poc_dme_supplies.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_eligibility/poc_eligibility.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_functional_limitations/poc_functional_limitations.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_interventions_goals/poc_interventions_goals.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_mental_status/poc_mental_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_nutritional_requirements/poc_nutritional_requirements.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_prognosis/poc_prognosis.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_rehab_potential/poc_rehab_potential.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_safety_measures/poc_safety_measures.dart';

/// The Plan of Care section of [section] (a key of [kPocOrderSections]).
Widget pocSectionWidget(String section) => switch (section) {
      'activities-permitted' => const PocActivitiesPermitted(),
      'advance-directives' => const PocAdvanceDirectives(),
      'diagnosis' => const PocDiagnosis(),
      'discharge-planning' => const PocDischargePlanning(),
      'dme-supplies' => const PocDmeSupplies(),
      'eligibility' => const PocEligibility(),
      'functional-limitations' => const PocFunctionalLimitations(),
      'interventions-goals' => const PocInterventionsGoals(),
      'mental-status' => const PocMentalStatus(),
      'nutritional-requirements' => const PocNutritionalRequirements(),
      'prognosis' => const PocPrognosis(),
      'rehab-potential' => const PocRehabPotential(),
      'safety-measures' => const PocSafetyMeasures(),
      _ => const SizedBox.shrink(),
    };

/// Physician Order → Plan of Care: one section of the patient's Plan of Care,
/// the same one the Plan of Care page has. What is changed here is written in
/// the open order ([patientFormId]), never in a second one, and its S-BAR gets
/// the note ([onOrderNote]). Closing it comes back to the order.
class PocOrderSectionDialog extends StatefulWidget {
  const PocOrderSectionDialog({
    super.key,
    required this.ptId,
    required this.section,
    required this.patientFormId,
    this.onOrderNote,
    this.api,
    this.child,
  });

  final int ptId;
  final String section;
  final int patientFormId;
  final void Function(String note)? onOrderNote;

  /// Replace the APIs and the section in tests.
  @visibleForTesting
  final PocOrderApi? api;
  @visibleForTesting
  final Widget? child;

  @override
  State<PocOrderSectionDialog> createState() => _PocOrderSectionDialogState();
}

class _PocOrderSectionDialogState extends State<PocOrderSectionDialog> {
  late final PocOrderController _orders = PocOrderController(
    widget.api ?? PocOrderApi.of(context, widget.ptId),
    orderFormId: widget.patientFormId,
    onlySection: widget.section,
    onOrderNote: widget.onOrderNote,
  )..load();

  @override
  void dispose() {
    _orders.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return DialogueTemplateNoButtons(
      width: 900,
      height: (size.height * 0.8).clamp(320.0, 720.0),
      title: kPocOrderSections[widget.section] ?? 'Plan of Care',
      body: const [],
      // A Scaffold, so messages show over the dialog, not behind it.
      expandedBody: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: PocScope(
            ptId: widget.ptId,
            child: PocOrderScope(
              controller: _orders,
              child: Column(
                children: [
                  const PocOrderBar(),
                  Expanded(child: widget.child ?? pocSectionWidget(widget.section)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
