import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';

Marker _m(String id, double lat, double lng) =>
    Marker(markerId: MarkerId(id), position: LatLng(lat, lng));

void main() {
  test('bounds cover every patient, clinician and 0,0 left out', () {
    final u = EmrMapMarkers.fitPatients([
      _m('clinician', 40.0, -100.0),
      _m('visit_1', 34.0, -118.3),
      _m('visit_2', 34.2, -118.1),
      _m('visit_3', 0, 0),
    ])!;
    final json = u.toJson() as List;
    expect(json[0], 'newLatLngBounds');
    expect(json[1], [
      [34.0, -118.3],
      [34.2, -118.1]
    ]);
  });

  test('one address zooms in instead of fitting bounds', () {
    final u = EmrMapMarkers.fitPatients([
      _m('visit_1', 34.0, -118.3),
      _m('visit_2', 34.0002, -118.3001),
    ])!;
    expect((u.toJson() as List)[0], 'newLatLngZoom');
  });

  test('no patients → null (caller keeps clinician view)', () {
    expect(EmrMapMarkers.fitPatients([_m('clinician', 34, -118)]), isNull);
  });
}
