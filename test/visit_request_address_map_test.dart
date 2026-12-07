import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visit_request_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_request_address_map_popup.dart';

void main() {
  test('sample keeps the row patient as the one requested', () {
    final d = VisitRequestMapData.sample(patientName: 'Lucas Garcia', address: '1 Main St');
    expect(d.requested!.name, 'Lucas Garcia');
    expect(d.requested!.address, '1 Main St');
    expect(d.patients.where((p) => p.isRequested), hasLength(1));
    expect(d.zone.length, greaterThan(2));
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
