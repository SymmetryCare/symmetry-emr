import 'package:google_maps_flutter/google_maps_flutter.dart';

/// What the New Visit Request address map shows: the clinician's home, their
/// zone and the patients they see on [date], one of them the patient the
/// request is for.
///
/// TODO(backend): no API yet; the popup uses [VisitRequestMapData.sample].
/// Suggested: GET /visit-request/{visitId}/map?date=YYYY-MM-DD returning
/// { clinician_home: {lat, lng}, zone: [[lat, lng], …],
///   patients: [{patient_id, name, image_url, address, lat, lng, is_requested}] }
/// and build this class from it.
class VisitRequestMapData {
  final LatLng clinicianHome;
  final List<LatLng> zone;
  final List<VisitRequestMapPatient> patients;

  const VisitRequestMapData({
    required this.clinicianHome,
    required this.zone,
    required this.patients,
  });

  VisitRequestMapPatient? get requested =>
      patients.where((p) => p.isRequested).firstOrNull;

  /// Static stand-in until the backend sends real locations. The requested
  /// patient keeps the row's own name, photo and address.
  factory VisitRequestMapData.sample({
    required String patientName,
    String? patientImage,
    required String address,
  }) {
    return VisitRequestMapData(
      clinicianHome: const LatLng(39.255, -120.72),
      zone: const [
        LatLng(39.98, -122.33),
        LatLng(39.98, -121.05),
        LatLng(39.82, -120.62),
        LatLng(39.55, -120.38),
        LatLng(39.22, -120.10),
        LatLng(38.90, -119.95),
        LatLng(38.70, -120.10),
        LatLng(38.72, -120.95),
        LatLng(38.70, -121.40),
        LatLng(38.70, -121.95),
        LatLng(38.98, -122.02),
        LatLng(39.30, -122.02),
        LatLng(39.58, -122.42),
      ],
      patients: [
        VisitRequestMapPatient(
          id: 'requested',
          name: patientName,
          imageUrl: patientImage,
          address: address,
          position: const LatLng(39.56, -121.58),
          isRequested: true,
        ),
        const VisitRequestMapPatient(
          id: 's1',
          name: 'John Smith',
          address: '420 W Wood St, Willows, CA 95988',
          position: LatLng(39.52, -122.12),
        ),
        const VisitRequestMapPatient(
          id: 's2',
          name: 'Maria Lopez',
          address: '118 5th St, Arbuckle, CA 95912',
          position: LatLng(39.03, -122.08),
        ),
        const VisitRequestMapPatient(
          id: 's3',
          name: 'Michel Brown',
          address: '980 Plumas St, Yuba City, CA 95991',
          position: LatLng(39.15, -121.62),
        ),
        const VisitRequestMapPatient(
          id: 's4',
          name: 'Anna White',
          address: '305 Main St, Williams, CA 95987',
          position: LatLng(38.84, -121.92),
        ),
        const VisitRequestMapPatient(
          id: 's5',
          name: 'David Lee',
          address: '1520 Bird St, Oroville, CA 95965',
          position: LatLng(39.36, -121.27),
        ),
      ],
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
