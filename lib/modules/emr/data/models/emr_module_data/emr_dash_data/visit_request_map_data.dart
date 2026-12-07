import 'package:google_maps_flutter/google_maps_flutter.dart';

/// What the New Visit Request address map shows: the clinician's home, their
/// zone and the patients they see on [date], one of them the patient the
/// request is for.
///
/// From GET /patient-visits/request-map/{visitId}?date=YYYY-MM-DD:
/// { date, clinician: {employeeId, name}, clinicianHome: {lat, lng} | null,
///   zoneName, zone: [{lat, lng}], unplaced,
///   patients: [{patientId, visitId, name, imageUrl, address, lat, lng, isRequested}] }
class VisitRequestMapData {
  /// Null when neither the clinician's address nor their office is placed.
  final LatLng? clinicianHome;
  final List<LatLng> zone;
  final List<VisitRequestMapPatient> patients;
  final String? clinicianName;
  final String? zoneName;

  /// Patients that day whose address could not be placed on the map.
  final int unplaced;

  const VisitRequestMapData({
    required this.clinicianHome,
    required this.zone,
    required this.patients,
    this.clinicianName,
    this.zoneName,
    this.unplaced = 0,
  });

  VisitRequestMapPatient? get requested =>
      patients.where((p) => p.isRequested).firstOrNull;

  static double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');

  static LatLng? _point(Object? v) {
    if (v is! Map) return null;
    final lat = _num(v['lat']), lng = _num(v['lng']);
    return lat == null || lng == null ? null : LatLng(lat, lng);
  }

  factory VisitRequestMapData.fromJson(Map<String, dynamic> j) {
    final clinician = j['clinician'];
    final name = clinician is Map ? '${clinician['name'] ?? ''}'.trim() : '';
    return VisitRequestMapData(
      clinicianHome: _point(j['clinicianHome']),
      zone: [
        for (final p in (j['zone'] as List? ?? const []))
          if (_point(p) case final LatLng point) point,
      ],
      patients: [
        for (final p in (j['patients'] as List? ?? const []))
          if (p is Map && _point(p) != null)
            VisitRequestMapPatient(
              id: '${p['visitId'] ?? p['patientId']}',
              name: '${p['name'] ?? ''}'.trim(),
              imageUrl: (p['imageUrl'] as String?)?.trim().isNotEmpty == true ? p['imageUrl'] as String : null,
              address: '${p['address'] ?? ''}'.trim(),
              position: _point(p)!,
              isRequested: p['isRequested'] == true,
            ),
      ],
      clinicianName: name.isEmpty ? null : name,
      zoneName: (j['zoneName'] as String?)?.trim().isNotEmpty == true ? j['zoneName'] as String : null,
      unplaced: _num(j['unplaced'])?.toInt() ?? 0,
    );
  }
}

class VisitRequestMapPatient {
  final String id;
  final String name;
  final String? imageUrl;
  final String address;
  final LatLng position;
  final bool isRequested;

  const VisitRequestMapPatient({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.address,
    required this.position,
    this.isRequested = false,
  });
}
