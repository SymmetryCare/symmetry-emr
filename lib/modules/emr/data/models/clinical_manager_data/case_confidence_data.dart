class CaseConferenceResponseData {
  final List<CaseConferenceData>? data;
  final int? total;
  final int? page;
  final int? limit;

  CaseConferenceResponseData({
    required this.data,
    this.total,
    this.page,
    this.limit,
  });
}

class CaseConferenceData {
  final int patientFormId;
  final int formId;
  final String formName;
  final String status;
  final String createdAt;
  final String updatedAt;
  final String dateOfSubmission;
  final String category;
  final String? decision;
  final String? frequency;
  final String? agency;
  /// Each discipline's Recert/Discharge decision; null when none is saved.
  final RecertDecisionsData? recertDecisions;
  final CaseConferencePatientData patient;
  final CaseConferenceClinicianData clinician;
  final List<CaseConferenceStatusHistoryData> statusHistory;

  CaseConferenceData({
    required this.patientFormId,
    required this.formId,
    required this.formName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.dateOfSubmission,
    required this.category,
    this.decision,
    this.frequency,
    this.agency,
    required this.patient,
    required this.clinician,
    required this.statusHistory,
    this.recertDecisions,
  });

  /// Reads one row. Every field may be missing: a form that is not submitted
  /// has no `date_of_submission`, and a row can have no clinician. One such
  /// row must not empty the whole list.
  factory CaseConferenceData.fromJson(Map<String, dynamic> item) {
    final patient = _map(item['patient']);
    final diagnosis = _map(patient['primary_diagnosis']);
    final clinician = _map(item['clinician']);
    return CaseConferenceData(
      patientFormId: _int(item['patient_form_id']),
      formId: _int(item['form_id']),
      formName: _str(item['formName']),
      status: _str(item['status']),
      createdAt: _str(item['created_at']),
      updatedAt: _str(item['updated_at']),
      dateOfSubmission: _str(item['date_of_submission']),
      category: _str(item['category']),
      decision: _strOrNull(item['decision']),
      frequency: _strOrNull(item['frequency']),
      agency: _strOrNull(item['agency']),
      patient: CaseConferencePatientData(
        ptId: _int(patient['pt_id']),
        // Never empty: the avatars take the first letter of each word.
        name: _strOrNull(patient['name']) ?? 'Unknown patient',
        mrn: _int(patient['mrn']),
        chartNo: _str(patient['chart_no']),
        primaryInsurance: _str(patient['primary_insurance']),
        insuranceCategory: _str(patient['insurance_category']),
        insuranceEligibilityStatus:
            _str(patient['insurance_eligibility_status']),
        fkPtPrimaryDiagnosis: _int(patient['fk_pt_primary_diagnosis']),
        primaryDiagnosis: CaseConferenceDiagnosisData(
          dgnId: _int(diagnosis['dgn_id']),
          dgnName: _str(diagnosis['dgn_name']),
          dgnCode: _str(diagnosis['dgn_code']),
        ),
      ),
      clinician: CaseConferenceClinicianData(
        staffId: _int(clinician['staff_id']),
        name: _str(clinician['name']),
        imgurl: _str(clinician['imgurl']),
        color: _str(clinician['color']),
        abbreviation: _str(clinician['abbreviation']),
      ),
      statusHistory: [
        for (final h in _list(item['status_history']))
          CaseConferenceStatusHistoryData(
            fromStatus: _str(h['from_status']),
            toStatus: _str(h['to_status']),
            note: _strOrNull(h['note']),
            changedBy: CaseConferenceChangedByData(
              employeeId: _int(_map(h['changed_by'])['employee_id']),
              name: _str(_map(h['changed_by'])['name']),
            ),
            changedAt: _str(h['changed_at']),
          ),
      ],
      recertDecisions: RecertDecisionsData.fromJson(item['recertDecisions']),
    );
  }
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? [for (final e in v) if (e is Map) _map(e)] : const [];

String _str(dynamic v) => v?.toString().trim() ?? '';

String? _strOrNull(dynamic v) {
  final s = _str(v);
  return s.isEmpty ? null : s;
}

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse(_str(v)) ?? 0;

/// `recertDecisions` of a Case Conference row: what each discipline decided on
/// the EMR dashboard for one episode.
class RecertDecisionsData {
  final int episodeNo;
  final List<DisciplineDecisionData> disciplines;

  /// The visit that is the episode's Recert OASIS, e.g. "RN" on a date.
  final String oasisDiscipline;
  final String oasisDate;

  const RecertDecisionsData({
    this.episodeNo = 0,
    required this.disciplines,
    this.oasisDiscipline = '',
    this.oasisDate = '',
  });

  /// Null when nothing is decided yet.
  static RecertDecisionsData? fromJson(dynamic json) {
    final map = _map(json);
    final disciplines = [
      for (final d in _list(map['disciplines']))
        if (_str(d['decision']).isNotEmpty) DisciplineDecisionData.fromJson(d),
    ];
    if (disciplines.isEmpty) return null;
    final oasis = _map(map['recertOasis']);
    return RecertDecisionsData(
      episodeNo: _int(map['episodeNo']),
      disciplines: disciplines,
      oasisDiscipline: _str(oasis['discipline']),
      oasisDate: _str(oasis['date']),
    );
  }

  /// "RN, PT" for the disciplines that recert (or discharge).
  String names({required bool recert}) => disciplines
      .where((d) => d.isRecert == recert)
      .map((d) => d.discipline)
      .join(', ');
}

class DisciplineDecisionData {
  final String discipline;
  final bool isRecert;
  final String reason;
  final String dischargeDate;
  final String decidedByName;
  final String decidedAt;

  const DisciplineDecisionData({
    required this.discipline,
    required this.isRecert,
    this.reason = '',
    this.dischargeDate = '',
    this.decidedByName = '',
    this.decidedAt = '',
  });

  factory DisciplineDecisionData.fromJson(Map<String, dynamic> d) =>
      DisciplineDecisionData(
        discipline: _str(d['discipline']),
        isRecert: _str(d['decision']).toUpperCase().startsWith('RECERT'),
        reason: _str(d['reason']),
        dischargeDate: _str(d['dischargeDate']),
        decidedByName: _str(d['decidedByName']),
        decidedAt: _str(d['decidedAt']),
      );
}

class CaseConferencePatientData {
  final int ptId;
  final String name;
  final int mrn;
  final String chartNo;
  final String primaryInsurance;
  final String insuranceCategory;
  final String insuranceEligibilityStatus;
  final int fkPtPrimaryDiagnosis;
  final CaseConferenceDiagnosisData primaryDiagnosis;

  CaseConferencePatientData({
    required this.ptId,
    required this.name,
    required this.mrn,
    required this.chartNo,
    required this.primaryInsurance,
    required this.insuranceCategory,
    required this.insuranceEligibilityStatus,
    required this.fkPtPrimaryDiagnosis,
    required this.primaryDiagnosis,
  });
}

class CaseConferenceDiagnosisData {
  final int dgnId;
  final String dgnName;
  final String dgnCode;

  CaseConferenceDiagnosisData({
    required this.dgnId,
    required this.dgnName,
    required this.dgnCode,
  });
}

class CaseConferenceClinicianData {
  final int staffId;
  final String name;
  final String imgurl;
  final String color;
  final String abbreviation;

  CaseConferenceClinicianData({
    required this.staffId,
    required this.name,
    required this.imgurl,
    required this.color,
    required this.abbreviation,
  });
}

class CaseConferenceStatusHistoryData {
  final String fromStatus;
  final String toStatus;
  final String? note;
  final CaseConferenceChangedByData changedBy;
  final String changedAt;

  CaseConferenceStatusHistoryData({
    required this.fromStatus,
    required this.toStatus,
    this.note,
    required this.changedBy,
    required this.changedAt,
  });
}

class CaseConferenceChangedByData {
  final int employeeId;
  final String name;

  CaseConferenceChangedByData({
    required this.employeeId,
    required this.name,
  });
}