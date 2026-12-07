import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visit_request_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_request_address_map_popup.dart';

void main() {
  test('reads the request map from the API', () {
    final d = VisitRequestMapData.fromJson({
      'date': '2026-12-07',
      'clinician': {'employeeId': 4, 'name': 'Jerry Price'},
      'clinicianHome': {'lat': 39.25, 'lng': '-120.7'},
      'zoneName': 'North',
      'zone': [
        {'lat': 39.9, 'lng': -122.3},
        {'lat': 39.9, 'lng': -121.0},
        {'lat': 38.7, 'lng': -121.4},
        {'lat': 'x', 'lng': 1}, // dropped
      ],
      'patients': [
        {'patientId': 7, 'visitId': 70, 'name': 'Lucas Garcia', 'imageUrl': '', 'address': '1 Main St', 'lat': 39.56, 'lng': -121.58, 'isRequested': true},
        {'patientId': 8, 'visitId': 80, 'name': 'Anna White', 'address': null, 'lat': 38.84, 'lng': -121.92},
        {'patientId': 9, 'visitId': 90, 'name': 'No Place'}, // no coordinates: dropped
      ],
      'unplaced': 1,
    });
    expect(d.requested!.name, 'Lucas Garcia');
    expect(d.requested!.address, '1 Main St');
    expect(d.requested!.imageUrl, isNull);
    expect(d.patients, hasLength(2));
    expect(d.patients.where((p) => p.isRequested), hasLength(1));
    expect(d.zone, hasLength(3));
    expect(d.clinicianHome, const LatLng(39.25, -120.7));
    expect(d.clinicianName, 'Jerry Price');
    expect(d.unplaced, 1);
  });

  test('a map with no home or zone still reads', () {
    final d = VisitRequestMapData.fromJson({'clinicianHome': null, 'zone': [], 'patients': []});
    expect(d.clinicianHome, isNull);
    expect(d.zone, isEmpty);
    expect(d.requested, isNull);
  });

  test('dashed ring alternates dash and gap all the way round', () {
    const square = [LatLng(0, 0), LatLng(0, 1), LatLng(1, 1), LatLng(1, 0)];
    final dashes = dashedRing(square, dash: 0.1, gap: 0.1);
    // 4° of outline, 0.2° per dash + gap → about 20 dashes.
    expect(dashes.length, inInclusiveRange(19, 21));
    for (final d in dashes) {
      expect(d.length, greaterThanOrEqualTo(2));
    }
  });

  test('fitPoints frames home + requested patient', () {
    final u = EmrMapMarkers.fitPoints(const [LatLng(39.25, -120.7), LatLng(39.56, -121.58)])!;
    expect((u.toJson() as List)[0], 'newLatLngBounds');
  });

  testWidgets('patient and home icons draw', (tester) async {
    await tester.runAsync(() async {
      final p = await EmrMapMarkers.namedPatientIcon(photoUrl: null, name: 'Lucas Garcia', requested: true);
      final h = await EmrMapMarkers.clinicianHomeIcon();
      expect(p.anchor.dx, closeTo(0.5, 0.01));
      expect(h.anchor.dy, closeTo((4 + 30) / 38, 0.01));
      expect(p.icon, isNot(BitmapDescriptor.defaultMarker));
    });
    await tester.pumpWidget(const SizedBox());
  });
}
