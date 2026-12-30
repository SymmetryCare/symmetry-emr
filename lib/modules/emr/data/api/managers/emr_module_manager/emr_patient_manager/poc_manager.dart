import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/emr_repository/emr_patient_repo/poc_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/allergy_order_status.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';

/// A failed Plan of Care call, with the message to show the clinician
/// (the backend's 422 text such as "Enter a value for ...", or a generic one).
class PocApiError implements Exception {
  final String message;
  final int? statusCode;
  const PocApiError(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

PocApiError _toError(Object e) {
  if (e is PocApiError) return e;
  if (e is DioException) {
    final code = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      final text = m is List ? m.join('\n') : m.toString();
      if (text.isNotEmpty) return PocApiError(text, code);
    }
    if (code == 403) {
      return const PocApiError('You do not have access to this patient.', 403);
    }
    if (code == 404) {
      return const PocApiError('Nothing found for this patient.', 404);
    }
    if (code == 409) {
      return const PocApiError(
          'This plan of care is read-only or was changed by someone else. Reload and try again.',
          409);
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return const PocApiError('Could not reach the server. Check your connection.');
    }
    return PocApiError('Request failed${code == null ? '' : ' ($code)'}.', code);
  }
  return const PocApiError('Something went wrong.');
}

Future<T> _guard<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    print('POC api error: $e');
    throw _toError(e);
  }
}

/// Bumped after a Physician Order is created, written in or deleted here, so
/// an open Physician Orders list reloads (it can sit under the Plan of Care
/// page while orders are made there).
final ValueNotifier<int> physicianOrdersChanged = ValueNotifier<int>(0);

/// [_guard] for a call that changes Physician Orders: bumps
/// [physicianOrdersChanged] once it has succeeded.
Future<T> _orderWrite<T>(Future<T> Function() run) async {
  final out = await _guard(run);
  physicianOrdersChanged.value++;
  return out;
}

// ── Checklist sections ──────────────────────────────────────────────────────
Future<PocSectionData> getPocSection(BuildContext context, int ptId, String sectionKey) =>
    _guard(() async {
      final r = await Api(context)
          .get(path: PocRepository.section(ptId: ptId, sectionKey: sectionKey));
      return PocSectionData.fromJson(r.data);
    });

Future<PocSectionOptions> getPocSectionOptions(BuildContext context, String sectionKey) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.sectionOptions(sectionKey));
      return PocSectionOptions.fromJson(r.data);
    });

/// [categories]: `[{categoryKey, items: [{optionId, value?} | {customText}]}]`.
/// Returns the section as it is after the save.
Future<PocSectionData> savePocSection(
  BuildContext context,
  int ptId,
  String sectionKey,
  List<Map<String, dynamic>> categories,
) =>
    _guard(() async {
      final r = await Api(context).patch(
        path: PocRepository.section(ptId: ptId, sectionKey: sectionKey),
        data: {'categories': categories},
      );
      return PocSectionData.fromJson(r.data);
    });

// ── Eligibility ─────────────────────────────────────────────────────────────
Future<PocEligibilityData> getPocEligibility(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.eligibility(ptId: ptId));
      return PocEligibilityData.fromJson(r.data);
    });

Future<PocEligibilityOptions> getPocEligibilityOptions(BuildContext context) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.eligibilityOptions());
      return PocEligibilityOptions.fromJson(r.data);
    });

Future<PocEligibilityData> savePocEligibility(
        BuildContext context, int ptId, Map<String, dynamic> body) =>
    _guard(() async {
      final r = await Api(context)
          .patch(path: PocRepository.eligibility(ptId: ptId), data: body);
      return PocEligibilityData.fromJson(r.data);
    });

// ── Diagnoses ───────────────────────────────────────────────────────────────
Future<PocDiagnoses> getPocDiagnoses(BuildContext context, int ptId) => _guard(() async {
      final r = await Api(context).get(path: PocRepository.diagnoses(ptId: ptId));
      return PocDiagnoses.fromJson(r.data);
    });

Future<PocDiagnoses> savePocDiagnoses(
        BuildContext context, int ptId, Map<String, dynamic> body) =>
    _guard(() async {
      final r = await Api(context)
          .patch(path: PocRepository.diagnoses(ptId: ptId), data: body);
      return PocDiagnoses.fromJson(r.data);
    });

Future<List<PocIcdResult>> searchPocIcd(BuildContext context, String q) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.icdSearch(q: q));
      final list = r.data is List ? r.data as List : const [];
      return [
        for (final e in list)
          if (e is Map)
            PocIcdResult(
                (e['icd10Code'] ?? '').toString(), (e['description'] ?? '').toString()),
      ];
    });

// ── Interventions / goals, frequencies ──────────────────────────────────────
Future<PocInterventionsGoalsData> getPocInterventionsGoals(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.interventionsGoals(ptId: ptId));
      return PocInterventionsGoalsData.fromJson(r.data);
    });

Future<PocFrequenciesData> getPocFrequencies(BuildContext context, int ptId) => _guard(() async {
      final r = await Api(context).get(path: PocRepository.frequencies(ptId: ptId));
      return PocFrequenciesData.fromJson(r.data);
    });

// ── Medications and allergies ───────────────────────────────────────────────
Future<PocMedicationList> getPocMedications(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.medications(ptId: ptId));
      return PocMedicationList.fromJson(r.data);
    });

/// GET /patient-medications/discontinued: newest discontinued first.
Future<PocMedicationList> getPocDiscontinuedMedications(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.discontinued(ptId: ptId));
      return PocMedicationList.fromJson(r.data);
    });

/// POST /patient-medications ([body] from medicationBody in add_medication_rules.dart).
/// POST /patient-medications; the new medication's id (null when not returned).
Future<int?> createPocMedication(BuildContext context, Map<String, dynamic> body) =>
    _guard(() async {
      final r = await Api(context).post(path: PocRepository.medicationsRoot(), data: body);
      final data = r.data;
      return data is Map ? (data['id'] as num?)?.toInt() : null;
    });

/// POST /patient-medications/:id/discontinue (date YYYY-MM-DD); the medication as it is now.
Future<PocMedicationData?> discontinuePocMedication(
        BuildContext context, int medicationId, {required String date}) =>
    _guard(() async {
      final r = await Api(context).post(
        path: '${PocRepository.medication(medicationId: medicationId)}/discontinue',
        data: {'date': date},
      );
      final data = r.data;
      return data is Map ? PocMedicationData.fromJson(data.cast<String, dynamic>()) : null;
    });

/// POST /patient-medications/:id/hold with the Hold popup's choices.
Future<PocMedicationData?> holdPocMedication(
        BuildContext context, int medicationId, Map<String, dynamic> body) =>
    _guard(() async {
      final r = await Api(context).post(
        path: '${PocRepository.medication(medicationId: medicationId)}/hold',
        data: body,
      );
      final data = r.data;
      return data is Map ? PocMedicationData.fromJson(data.cast<String, dynamic>()) : null;
    });

/// POST /patient-medications/:id/resume: back to active.
Future<void> resumePocMedication(BuildContext context, int medicationId) => _guard(() async {
      await Api(context)
          .post(path: '${PocRepository.medication(medicationId: medicationId)}/resume', data: {});
    });

/// POST /physician-orders/medications: ONE Physician Order (the chart's order
/// form) for the ticked medications. Returns the order form's patientFormId.
/// [combineWith]: today's pending order to write them in instead (5.3.1).
Future<int> createPocMedicationsOrderForm(BuildContext context,
        {required int ptId, required List<int> medicationIds, int? combineWith}) =>
    _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/medications',
        data: {
          'patientId': ptId,
          'medicationIds': medicationIds,
          if (combineWith != null) 'combineWith': combineWith,
        },
      );
      final data = r.data;
      return data is Map ? ((data['patientFormId'] as num?)?.toInt() ?? 0) : 0;
    });

/// POST /physician-orders/form/:patientFormId/medications: writes the
/// medications in that open Physician Order (Edit Medications from the
/// order, 5.2.7), never a second order. Returns the order's medication note
/// for its S-BAR (medication lines + drug interactions).
Future<String> addMedicationsToPhysicianOrder(BuildContext context,
        {required int patientFormId, required List<int> medicationIds}) =>
    _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/form/$patientFormId/medications',
        data: {'medicationIds': medicationIds},
      );
      final data = r.data;
      return data is Map ? (data['note'] as String? ?? '') : '';
    });

/// POST /physician-orders/allergies: ONE Physician Order for the allergy
/// changes that need one (Edit Allergies → Create Order, 6.1). Returns the
/// order form's patientFormId. [combineWith]: today's pending order to write
/// them in instead (5.3.1). [allergyIds]: the ticked allergies to order.
Future<int> createPocAllergyOrderForm(BuildContext context,
        {required int ptId, int? combineWith, List<int>? allergyIds}) =>
    _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/allergies',
        data: {
          'patientId': ptId,
          if (combineWith != null) 'combineWith': combineWith,
          if (allergyIds != null) 'allergyIds': allergyIds,
        },
      );
      final data = r.data;
      return data is Map ? ((data['patientFormId'] as num?)?.toInt() ?? 0) : 0;
    });

/// POST /physician-orders/form/:patientFormId/allergies: writes the allergy
/// changes in that open Physician Order (Edit Allergies from the order, 6.4),
/// never a second order. Returns the order's allergy note for its S-BAR
/// ('' when it has none).
Future<String> addAllergiesToPhysicianOrder(BuildContext context, {required int patientFormId}) =>
    _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/form/$patientFormId/allergies',
        data: const <String, dynamic>{},
      );
      final data = r.data;
      return data is Map ? (data['note'] as String? ?? '') : '';
    });

/// PATCH /patient-medications/:id: the backend marks it "changed".
Future<void> updatePocMedication(
        BuildContext context, int medicationId, Map<String, dynamic> body) =>
    _guard(() async {
      await Api(context)
          .patch(path: PocRepository.medication(medicationId: medicationId), data: body);
    });

/// DELETE /patient-medications/:id: a new medication with no order (added by mistake).
Future<void> deletePocMedication(BuildContext context, int medicationId) => _guard(() async {
      await Api(context).delete(path: PocRepository.medication(medicationId: medicationId));
    });

/// The patient's pending Physician Order (not sent for signature), asked
/// about on Create Order (5.3.1).
class PendingPhysicianOrder {
  const PendingPhysicianOrder({required this.patientFormId, required this.date, required this.sameDay});

  final int patientFormId;

  /// YYYY-MM-DD, the day it was started.
  final String date;

  /// Started today: only then can it be combined.
  final bool sameDay;

  static PendingPhysicianOrder? fromJson(Object? data) {
    if (data is! Map) return null;
    final id = data['patientFormId'];
    if (id is! num || id <= 0) return null;
    return PendingPhysicianOrder(
      patientFormId: id.toInt(),
      date: '${data['date'] ?? ''}',
      sameDay: data['sameDay'] == true,
    );
  }
}

/// GET /physician-orders/pending: the patient's pending Physician Order, or null.
Future<PendingPhysicianOrder?> getPendingPhysicianOrder(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: '${PocRepository.ordersRoot()}/pending?patientId=$ptId');
      return PendingPhysicianOrder.fromJson(r.data);
    });

/// GET /physician-orders/deletable: the patient's Physician Order forms the
/// signed-in user can delete (not sent for signature; a manager or the
/// clinician who made it), and where each order is (Sent for signature, …).
Future<PhysicianOrdersAccess> getDeletablePhysicianOrders(BuildContext context, int ptId, {int? episodeId}) =>
    _guard(() async {
      final r = await Api(context).get(
          path: '${PocRepository.ordersRoot()}/deletable?patientId=$ptId'
              '${episodeId != null && episodeId > 0 ? '&episodeId=$episodeId' : ''}');
      return PhysicianOrdersAccess.fromJson(r.data);
    });

/// DELETE /physician-orders/form/:patientFormId: deletes a Physician Order not
/// sent for signature and everything it added (5.3.2). Returns how many
/// medications, allergies, diagnoses and interventions it took back.
Future<Map<String, int>> deletePhysicianOrderForm(BuildContext context, int patientFormId) =>
    _orderWrite(() async {
      final r = await Api(context).delete(path: '${PocRepository.ordersRoot()}/form/$patientFormId');
      final undone = r.data is Map ? (r.data as Map)['undone'] : null;
      return {
        if (undone is Map)
          for (final e in undone.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
      };
    });

/// The medication list, with each one's dose types. Until the backend has that
/// list, only the names already used in this agency, without dose types.
Future<List<DrugOption>> searchPocDrugs(BuildContext context, String q) => _guard(() async {
      final r = await Api(context).get(path: PocRepository.drugSearch(q: q));
      return DrugOption.listFrom(r.data);
    });

/// GET /drugs/dose-types: every dose type. It fails on a backend that does not
/// have dose types yet, which then takes a dose as text only.
Future<List<DoseType>> getPocDoseTypes(BuildContext context) => _guard(() async {
      final r = await Api(context).get(path: PocRepository.doseTypes());
      return DoseType.listFrom(r.data);
    });

/// The patient's Plan of Care physician order rows (GET /physician-orders),
/// newest first; see medicationOrdersFrom.
Future<List<dynamic>> getPocOrders(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.orders(ptId: ptId));
      return r.data is List ? r.data as List : const [];
    });

/// POST /physician-orders for one medication.
Future<void> createPocMedicationOrder(
  BuildContext context, {
  required int ptId,
  required String type,
  required String summary,
  required int medicationId,
}) =>
    _orderWrite(() async {
      await Api(context).post(path: PocRepository.ordersRoot(), data: {
        'patientId': ptId,
        'type': type,
        'summary': summary,
        'relatedId': medicationId,
      });
    });

Future<List<PocAllergyData>> getPocAllergies(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.allergies(ptId: ptId));
      final list = r.data is List ? r.data as List : const [];
      return [
        for (final e in list)
          if (e is Map) PocAllergyData.fromJson(Map<String, dynamic>.from(e)),
      ];
    });

Future<void> createPocAllergy(
  BuildContext context, {
  required int ptId,
  required String allergen,
  required String reaction,
  required String startDate,
  int? patientFormId,
}) =>
    _guard(() async {
      await Api(context).post(path: PocRepository.allergiesRoot(), data: {
        'patientId': ptId,
        'allergen': allergen,
        'reaction': reaction,
        'startDate': startDate,
        // The form it was added in (a Physician Order: deleting it takes the allergy back).
        if (patientFormId != null && patientFormId > 0) 'patientFormId': patientFormId,
      });
    });

/// Edit Allergies → Allergy: common allergens (all of them when [q] is
/// empty) and the ones already used in this agency.
Future<List<String>> searchPocAllergens(BuildContext context, String q) => _guard(() async {
      final r = await Api(context)
          .get(path: PocRepository.allergenSearch(q: q, limit: q.trim().length < 2 ? 100 : 20));
      final list = r.data is List ? r.data as List : const [];
      return [
        for (final e in list)
          if (e is Map && '${e['allergen'] ?? ''}'.trim().isNotEmpty) '${e['allergen']}'.trim(),
      ];
    });

/// GET /patient-allergies/order-status: which allergies need an order and
/// each other allergy's latest order (Edit Allergies, like Add Medications).
Future<AllergyOrderStatus> getAllergyOrderStatus(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: '${PocRepository.allergiesRoot()}/order-status?patientId=$ptId');
      return AllergyOrderStatus.fromJson(r.data);
    });

/// PATCH /patient-allergies/:id: Edit Allergies → Edit changes an allergy's
/// reaction and start date (its name stays: a different allergy is removed and
/// added). [patientFormId]: the form it was changed in (a Physician Order).
Future<void> updatePocAllergy(
  BuildContext context,
  int allergyId, {
  required String reaction,
  required String startDate,
  int? patientFormId,
}) =>
    _guard(() async {
      await Api(context).patch(path: PocRepository.allergy(allergyId: allergyId), data: {
        'reaction': reaction,
        if (startDate.isNotEmpty) 'startDate': startDate,
        if (patientFormId != null && patientFormId > 0) 'patientFormId': patientFormId,
      });
    });

/// Ends the allergy (it stays in history). [patientFormId]: the form it was
/// removed in (a Physician Order: deleting it puts the allergy back).
Future<void> removePocAllergy(BuildContext context, int allergyId, {int? patientFormId}) =>
    _guard(() async {
      final form = patientFormId != null && patientFormId > 0 ? '?patientFormId=$patientFormId' : '';
      await Api(context).delete(path: '${PocRepository.allergy(allergyId: allergyId)}$form');
    });

/// The interaction check on the active medications and the allergies. Until the
/// backend has a drug database: duplicate therapy and allergies only.
Future<PocInteractionCheck> getPocInteractions(BuildContext context, int ptId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.interactions(ptId: ptId));
      try {
        return PocInteractionCheck.fromJson(r.data);
      } on FormatException {
        throw const PocApiError(
            'The interaction check could not be read. The medications were not checked.');
      }
    });

/// GET /patient-medications/:id/information: the "i" sheet, and the details
/// popup's classification and teaching. A 404 is a backend that does not have
/// it yet: unavailable.
Future<MedicationInformation> getMedicationInformation(
    BuildContext context, int medicationId) async {
  try {
    return await _guard(() async {
      final r = await Api(context)
          .get(path: PocRepository.medicationInformation(medicationId: medicationId));
      return MedicationInformation.fromJson(r.data);
    });
  } on PocApiError catch (e) {
    if (e.statusCode == 404) {
      return const MedicationInformation(status: MedicationInfoStatus.unavailable);
    }
    rethrow;
  }
}

// ── Orders for the other Plan of Care sections ──────────────────────────────
/// GET /plan-of-care/patient/:id/order-status: the Plan of Care changes that
/// need a Physician Order and each other item's latest order. Null on a
/// backend that does not have it yet (404): the sections then work without
/// orders, as before.
Future<PocOrderStatus?> getPocOrderStatus(BuildContext context, int ptId) async {
  try {
    return await _guard(() async {
      final r = await Api(context).get(path: PocRepository.orderStatus(ptId: ptId));
      return PocOrderStatus.fromJson(r.data);
    });
  } on PocApiError catch (e) {
    if (e.statusCode == 404) return null;
    rethrow;
  }
}

/// POST /physician-orders/plan-of-care: ONE Physician Order for the ticked
/// Plan of Care changes. Returns the order form's patientFormId.
/// [combineWith]: today's pending order to write them in instead (5.3.1).
Future<int> createPocChangesOrderForm(BuildContext context,
        {required int ptId, required List<int> changeIds, int? combineWith}) =>
    _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/plan-of-care',
        data: {
          'patientId': ptId,
          'changeIds': changeIds,
          if (combineWith != null) 'combineWith': combineWith,
        },
      );
      final data = r.data;
      return data is Map ? ((data['patientFormId'] as num?)?.toInt() ?? 0) : 0;
    });

/// POST /physician-orders/form/:patientFormId/plan-of-care: writes [section]'s
/// changes that have no order in that open Physician Order, never a second
/// one. Returns the order's Plan of Care note for its S-BAR ('' for none).
Future<String> addPocChangesToPhysicianOrder(BuildContext context,
    {required int patientFormId, required String section}) async {
  try {
    return await _orderWrite(() async {
      final r = await Api(context).post(
        path: '${PocRepository.ordersRoot()}/form/$patientFormId/plan-of-care',
        data: {'section': section},
      );
      final data = r.data;
      return data is Map ? (data['note'] as String? ?? '') : '';
    });
  } on PocApiError catch (e) {
    if (e.statusCode == 404) {
      throw const PocApiError(
          'The server cannot add it to the order. Write the change in the order yourself.', 404);
    }
    rethrow;
  }
}

// ── History and document ────────────────────────────────────────────────────
Future<List<PocHistoryEntry>> getPocItemHistory(BuildContext context, int itemId) =>
    _guard(() async {
      final r = await Api(context).get(path: PocRepository.itemHistory(itemId: itemId));
      return PocHistoryEntry.listFrom(r.data);
    });

Future<List<PocHistoryEntry>> getPocDiagnosisHistory(
        BuildContext context, int diagnosisId) =>
    _guard(() async {
      final r = await Api(context)
          .get(path: PocRepository.diagnosisHistory(diagnosisId: diagnosisId));
      return PocHistoryEntry.listFrom(r.data);
    });

Future<PocDocument> getPocDocument(BuildContext context, int ptId) => _guard(() async {
      final r = await Api(context).get(path: PocRepository.document(ptId: ptId));
      return PocDocument.fromJson(r.data);
    });
