import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// One lab result row of `GET /patient-form/emr?formCategory=lab_results`.
class LabResultItem {
  final int id;
  final String testName;
  final String? panel;
  final String? resultValue;
  final String? unit;
  final String? referenceRange;

  /// 'normal', 'high' or 'low' (lower case); null when the backend sent none.
  final String? flag;

  /// Wall-clock fields (see [ClinicTime]); never convert with toLocal().
  final DateTime? collectedAt;
  final DateTime? reportedAt;
  final String? orderedBy;
  final String? fileUrl;

  const LabResultItem({
    required this.id,
    required this.testName,
    this.panel,
    this.resultValue,
    this.unit,
    this.referenceRange,
    this.flag,
    this.collectedAt,
    this.reportedAt,
    this.orderedBy,
    this.fileUrl,
  });

  factory LabResultItem.fromJson(Map<String, dynamic> j) => LabResultItem(
        id: _int(j['id']),
        testName: _text(j['testName']) ?? kEmptyValue,
        panel: _text(j['panel']),
        resultValue: _text(j['resultValue']),
        unit: _text(j['unit']),
        referenceRange: _text(j['referenceRange']),
        flag: _text(j['flag'])?.toLowerCase(),
        collectedAt: ClinicTime.parse(_text(j['collectedAt'])),
        reportedAt: ClinicTime.parse(_text(j['reportedAt'])),
        orderedBy: _text(j['orderedBy']),
        fileUrl: _text(j['fileUrl']),
      );

  /// "7.4 %" - or just the value when there is no unit (urinalysis).
  String get resultText {
    final v = resultValue;
    if (v == null) return kEmptyValue;
    final u = unit;
    return u == null ? v : '$v $u';
  }
}

class LabResultsPage {
  final int total;
  final List<LabResultItem> items;
  const LabResultsPage({required this.total, required this.items});

  factory LabResultsPage.fromJson(Map<String, dynamic> j) {
    final list = (j['data'] is List ? j['data'] as List : const [])
        .whereType<Map>()
        .map((e) => LabResultItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return LabResultsPage(total: j['total'] is num ? (j['total'] as num).toInt() : list.length, items: list);
  }
}

/// One row of `GET /patient-medications`.
class MedicationRecord {
  final int id;
  final String name;
  final String? dose;
  final String? route;
  final String? frequency;
  final String? indication;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? prescriber;

  /// 'active' or 'discontinued'.
  final String status;
  final String? notes;

  /// The same row as the Plan of Care reads it, for the medication's popup.
  final PocMedicationData? details;

  const MedicationRecord({
    required this.id,
    required this.name,
    this.dose,
    this.route,
    this.frequency,
    this.indication,
    this.startDate,
    this.endDate,
    this.prescriber,
    required this.status,
    this.notes,
    this.details,
  });

  bool get isActive => status != 'discontinued';

  factory MedicationRecord.fromJson(Map<String, dynamic> j) => MedicationRecord(
        id: _int(j['id']),
        name: _text(j['name']) ?? kEmptyValue,
        dose: _text(j['dose']),
        route: _text(j['route']),
        frequency: _text(j['frequency']),
        indication: _text(j['indication']),
        startDate: ClinicTime.parse(_text(j['startDate'])),
        endDate: ClinicTime.parse(_text(j['endDate'])),
        prescriber: _text(j['prescriber']),
        status: (_text(j['status']) ?? 'active').toLowerCase(),
        notes: _text(j['notes']),
        // The chart's list calls the day it stopped endDate.
        details: PocMedicationData.fromJson({
          ...j,
          'status': _text(j['status'])?.toLowerCase(),
          if (_text(j['discontinuedDate']) == null) 'discontinuedDate': j['endDate'],
        }),
      );
}

List<MedicationRecord> parseMedications(Map<String, dynamic> j) =>
    (j['data'] is List ? j['data'] as List : const [])
        .whereType<Map>()
        .map((e) => MedicationRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

String? _text(Object? v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return s.isEmpty ? null : s;
}
