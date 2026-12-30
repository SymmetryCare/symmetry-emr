import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/data/patient_form_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_allergies/poc_allergies_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_order_section_dialog.dart';

/// Whether a checkbox option is the Physician Order's "Edit Medications":
/// ticking it opens the patient's Add Medications popup.
bool isEditMedications(String label) =>
    label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase() ==
    'edit medications';

/// Whether a Plan of Care option is "Allergies": picking it on a Physician
/// Order opens the patient's Edit Allergies popup.
bool isAllergiesOption(String label) =>
    label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase() ==
    'allergies';

/// The patient of a Physician Order (its patient form); null when it can't
/// be loaded.
Future<int?> _orderPatientId(BuildContext context, int patientFormId) async {
  PatientByPtIdFormModel? form;
  try {
    // Returns null (not a model) when the form can't be loaded.
    form = await getPatientFormByPatientID(context,
        patientFormId: patientFormId);
  } catch (_) {}
  final patientId = form?.patientId ?? 0;
  return form == null || patientId <= 0 ? null : patientId;
}

/// "Edit Medications" on a Physician Order: the patient's Add Medications
/// popup, opened from this order (no Create Order; closing comes back to
/// the order). What is added, changed or discontinued there is written in
/// this order, and its S-BAR gets the new medication lines and drug
/// interactions (5.2.7). Returns false when the patient can't be found.
Future<bool> openOrderMedications(BuildContext context,
    {required int patientFormId}) async {
  // The order on screen, whose S-BAR the new medication note goes in.
  FormBuilderProvider? form;
  try {
    form = Provider.of<FormBuilderProvider>(context, listen: false);
  } catch (_) {}
  final patientId = await _orderPatientId(context, patientFormId);
  if (patientId == null || !context.mounted) return false;
  await showDialog<bool>(
    context: context,
    builder: (_) => AddMedicationPopup(
      ptId: patientId,
      fromOrder: true,
      orderFormId: patientFormId,
      onOrderNote: (note) {
        if (form != null) applyOrderMedicationNote(form, note);
      },
    ),
  );
  return true;
}

/// Plan of Care → "Allergies" on a Physician Order: the patient's Edit
/// Allergies popup (the one Plan of Care → Medications opens), to check or
/// add allergies; closing it comes back to the order. Returns false when the
/// patient can't be found.
Future<bool> openOrderAllergies(BuildContext context,
    {required int patientFormId}) async {
  // The order on screen, whose S-BAR the allergy note goes in (6.4).
  FormBuilderProvider? form;
  try {
    form = Provider.of<FormBuilderProvider>(context, listen: false);
  } catch (_) {}
  final patientId = await _orderPatientId(context, patientFormId);
  if (patientId == null || !context.mounted) return false;
  await showDialog<void>(
    context: context,
    builder: (_) => PocAllergiesPopup(
      ptId: patientId,
      patientFormId: patientFormId,
      onOrderNote: (note) {
        if (form != null) applyOrderAllergyNote(form, note);
      },
    ),
  );
  return true;
}

/// Plan of Care → any other item on a Physician Order: that section of the
/// patient's Plan of Care. What is changed there is written in this order and
/// its S-BAR gets the Plan of Care changes; closing it comes back to the order.
/// Returns false when the patient can't be found.
Future<bool> openOrderPlanOfCareSection(BuildContext context,
    {required int patientFormId, required String section}) async {
  FormBuilderProvider? form;
  try {
    form = Provider.of<FormBuilderProvider>(context, listen: false);
  } catch (_) {}
  final patientId = await _orderPatientId(context, patientFormId);
  if (patientId == null || !context.mounted) return false;
  await showDialog<void>(
    context: context,
    builder: (_) => PocOrderSectionDialog(
      ptId: patientId,
      section: section,
      patientFormId: patientFormId,
      onOrderNote: (note) {
        if (form != null) applyOrderPlanOfCareNote(form, note);
      },
    ),
  );
  return true;
}
