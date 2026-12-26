import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/repository/form_builder_repository.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/widgets/patient_form_tab_popp.dart';

/// Status of a document that still needs work from the clinician.
enum OutstandingDocStatus { needCorrection, late, pending }

/// One row under "Outstanding Documentation" on the Patient Chart landing.
class OutstandingDoc {
  /// patient_form_id — what openVisitForm needs to open the form.
  final int? patientFormId;
  final String formName;

  /// Form / visit date; null when the API sends none.
  final DateTime? date;
  final OutstandingDocStatus status;

  /// Late rows only: the visit this form belongs to (logged when opened).
  final int? visitId;

  const OutstandingDoc({
    this.visitId,
    this.patientFormId,
    required this.formName,
    this.date,
    required this.status,
  });

  /// "OASIS Start of Care (04/12/2025)", or just the name without a date.
  String get label => date == null ? formName : '$formName (${usDate(date!)})';
}

/// Loads a patient's outstanding documentation for one chart + episode.
typedef OutstandingDocsLoader = Future<List<OutstandingDoc>> Function(
  BuildContext context, {
  required int patientId,
  required int chartId,
  required int episodeId,
});

/// Need Correction rows come from the same API as the dashboard's Needs
/// Correction popup (GET /patient-form/my-tasks?tab=needs_correction),
/// filtered to this patient / chart / episode. Late rows are this patient's
/// visits from the dashboard's Late Documentation list
/// (GET /patient-visits/clinician/dashboard-summary). Pending rows are the
/// patient's started forms for the episode (GET /patient-form/patient/:id)
/// that are not submitted yet and not already in Need Correction.
///
/// my-tasks and dashboard-summary are the logged-in user's own lists, so
/// Need Correction and Late show this user's items on the patient. The
/// summary has no episode on its rows, so Late is not narrowed to the
/// selected episode.
///
/// A form shows once: Need Correction before Late before Pending.
Future<List<OutstandingDoc>> loadOutstandingDocs(
  BuildContext context, {
  required int patientId,
  required int chartId,
  required int episodeId,
}) async {
  final (tasks, summary, forms) = await (
    getMyTasksList(
      context,
      tab: 'needs_correction',
      patientId: patientId,
      chartId: chartId > 0 ? chartId : null,
      episodeId: episodeId > 0 ? episodeId : null,
      page: 1,
      limit: 100,
    ),
    getDashboardSummary(context),
    chartId > 0 && episodeId > 0
        ? _getPatientForms(context, patientId, chartId, episodeId)
        : Future<Map<String, dynamic>>.value(const {}),
  ).wait;

  final corrections = needCorrectionDocs(tasks.data ?? const [], patientId);
  final late = lateDocs(
    summary?.late ?? const [],
    patientId,
    exclude: {for (final d in corrections) d.patientFormId ?? 0},
  );
  final pending = pendingDocs(
    forms,
    exclude: {for (final d in [...corrections, ...late]) d.patientFormId ?? 0},
  );
  return [...corrections, ...late, ...pending];
}

Future<Map<String, dynamic>> _getPatientForms(
    BuildContext context, int patientId, int chartId, int episodeId) async {
  final response = await Api(context).get(
    path: FormBuilderRepository.getPatientFormByPatientID(
      patientID: patientId,
      chartID: chartId,
      episodeID: episodeId,
    ),
  );
  if (response.statusCode != 200 || response.data is! Map) {
    throw StateError('Patient forms failed (${response.statusCode})');
  }
  return Map<String, dynamic>.from(response.data as Map);
}

/// my-tasks rows → Need Correction docs. Rows for other patients are
/// dropped in case the backend ignores the patientId filter.
List<OutstandingDoc> needCorrectionDocs(
    List<PhysicianOrderData> rows, int patientId) {
  final seen = <int>{};
  return [
    for (final r in rows)
      if (!r.isSupplyOrder &&
          r.patient.ptId == patientId &&
          (r.patientFormId <= 0 || seen.add(r.patientFormId)))
        OutstandingDoc(
          patientFormId: r.patientFormId > 0 ? r.patientFormId : null,
          formName: r.formType.trim().isEmpty ? 'Form' : r.formType.trim(),
          date: r.formDate.isEmpty ? null : parseAnyDate(r.formDate),
          status: OutstandingDocStatus.needCorrection,
        ),
  ];
}

/// Dashboard Late Documentation visits → Late docs for [patientId]. Visits
/// whose form is in [exclude] (already in Need Correction) are left out.
List<OutstandingDoc> lateDocs(List<SummaryVisit> visits, int patientId,
    {Set<int> exclude = const {}}) {
  final seen = <String>{};
  return [
    for (final v in visits)
      if (v.patientId == patientId &&
          !exclude.contains(v.patientFormId ?? 0) &&
          ((v.isNonVisit && v.patientFormId == null) || seen.add(v.rowKey)))
        OutstandingDoc(
          visitId: v.visitId > 0 ? v.visitId : null,
          patientFormId: v.patientFormId,
          formName: v.visitType.trim().isEmpty ? 'Visit' : v.visitType.trim(),
          date: v.documentDate == null
              ? null
              : DateUtils.dateOnly(v.documentDate!),
          status: OutstandingDocStatus.late,
        ),
  ];
}

/// Started forms ("filled" in GET /patient-form/patient/:id) that are not
/// submitted / approved yet, using the same rule as the Patient Forms tab.
/// Forms in a correction status, and ids in [exclude], belong to Need
/// Correction instead.
List<OutstandingDoc> pendingDocs(Map<String, dynamic> response,
    {Set<int> exclude = const {}}) {
  final filled = response['filled'];
  if (filled is! List) return const [];
  final seen = <int>{...exclude};
  final docs = <OutstandingDoc>[];
  for (final raw in filled) {
    if (raw is! Map) continue;
    final id = _int(raw['patient_form_id'] ?? raw['patientFormId']);
    final status = (raw['status'] ?? '').toString();
    final sections = raw['subForms'] is List ? raw['subForms'] as List : const [];
    final done = PatientFormCompletion.from(status, [
      for (final s in sections) s is Map && s['status'] == true,
    ]).isCompleted;
    if (done || status.toUpperCase().contains('CORRECTION')) continue;
    if (id > 0 && !seen.add(id)) continue;
    final name = (raw['formName'] ?? raw['form_name'] ?? '').toString().trim();
    docs.add(OutstandingDoc(
      patientFormId: id > 0 ? id : null,
      formName: name.isEmpty ? 'Form' : name,
      date: _firstDate(raw),
      status: OutstandingDocStatus.pending,
    ));
  }
  return docs;
}

// The patient forms response has no documented date field yet; take the
// first one present.
const _dateKeys = [
  'formDate', 'form_date', 'visitDate', 'visit_date',
  'scheduledDate', 'scheduled_date', 'createdAt', 'created_at',
];

DateTime? _firstDate(Map raw) {
  for (final k in _dateKeys) {
    final v = raw[k];
    if (v is String && v.trim().isNotEmpty) {
      final d = parseAnyDate(v.trim());
      if (d != null) return d;
    }
  }
  return null;
}

int _int(Object? v) => v is int ? v : int.tryParse('${v ?? ''}') ?? 0;
