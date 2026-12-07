import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_announcement_tab_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/emr_announcement_data.dart';

class TodaysVisitsMapScreen extends StatefulWidget {
  const TodaysVisitsMapScreen({super.key});

  @override
  State<TodaysVisitsMapScreen> createState() => _TodaysVisitsMapScreenState();
}

class _TodaysVisitsMapScreenState extends State<TodaysVisitsMapScreen> {
  GoogleMapController? _mapController;
  ClinicianVisitsMapData? _mapData;
  Set<Marker> _markers = {};
  CameraPosition _initialPosition = const CameraPosition(
    target: LatLng(34.0522, -118.2437),
    zoom: 12,
  );

  // This screen is "Today's Visits" specifically — it always shows today,
  // with no date navigation (unlike the date-navigable MapView screen).
  // FIX: pass today's date explicitly as a YYYY-MM-DD string rather than
  // relying on the manager defaulting to "today" internally, since
  // getClinicianTodayMapData now accepts a `selectedDate` param (used by
  // MapView to load other days) — this keeps this screen locked to today
  // and self-explanatory even if that internal default ever changes.
  String get _todayStr => ClinicTime.ymd();

  @override
  void initState() {
    super.initState();
    _loadMapData();
  }

  Future<void> _loadMapData() async {
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      final data = await getClinicianTodayMapData(
        context,
        clinicianId,
        _todayStr,
      );
      if (data == null || !mounted) return;
      final markers = await _buildMarkers(data);
      setState(() {
        _mapData = data;
        _markers = markers;
        _initialPosition = CameraPosition(
          target: LatLng(data.clinician.latitude, data.clinician.longitude),
          zoom: 12,
        );
      });
      // Frame every patient once the map is ready (clinician spot if none).
      _fitCamera();
    } catch (e) {
      print("Error loading map data $e");
    }
  }

  Future<Set<Marker>> _buildMarkers(ClinicianVisitsMapData data) async {
    final Set<Marker> markers = {};
    final Map<String, int> seen = {};

    // ── Clinician base marker (blue) ──────────────────────────────
    markers.add(
      Marker(
        markerId: const MarkerId('clinician'),
        position: LatLng(data.clinician.latitude, data.clinician.longitude),
        infoWindow: InfoWindow(title: data.clinician.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ),
    );

    // ── Visit numbered circle markers ─────────────────────────────
    for (final visit in data.visits) {
      final icon = await EmrMapMarkers.visitIcon(
        photoUrl: visit.patientImageUrl,
        name: visit.patientName,
        number: visit.visitNumber,
        ring: EmrMapMarkers.statusColor(visit.visitStatus),
      );
      // Visits at one address are fanned out so they do not hide each other.
      final spot = '${visit.latitude.toStringAsFixed(5)},${visit.longitude.toStringAsFixed(5)}';
      final nth = seen[spot] = (seen[spot] ?? -1) + 1;
      final pos = EmrMapMarkers.fanOut(visit.latitude, visit.longitude, nth);
      markers.add(
        Marker(
          markerId: MarkerId('visit_${visit.visitId}'),
          position: pos,
          infoWindow: InfoWindow(
            title: visit.patientName,
            snippet: visit.address,
          ),
          icon: icon,
          // The same visit details page a visit row opens.
          onTap: () {
            final nav = context.read<EMRNavigationController>();
            nav.passVisitId(id: visit.visitId);
            nav.openVisit();
          },
        ),
      );
    }
    return markers;
  }



  void _fitCamera() {
    final ctrl = _mapController;
    if (ctrl == null) return;
    if (EmrMapMarkers.fitPatients(_markers) == null) {
      ctrl.animateCamera(CameraUpdate.newCameraPosition(_initialPosition));
    } else {
      EmrMapMarkers.fitPatientsLater(ctrl, _markers, padding: 64);
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const Divider(height: 1),
          const SizedBox(height: 15),

          // ── Title row ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(left: 40, right: 20),
            child: InkWell(
              highlightColor: Colors.transparent,
              splashColor: Colors.transparent,
              hoverColor: Colors.transparent,
              onTap: () =>
                  context.read<EMRNavigationController>().closeMap(),
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: const Row(
                  children: [
                    Icon(Icons.arrow_back, color: Colors.black87, size: 20),
                    SizedBox(width: 8),
                    Text(
                      "Today's Visits",
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Legend row ─────────────────────────────────────────
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 42, vertical: 10),
            child: Row(
              children: [
                const Text(
                  "Today's Visits",
                  style: TextStyle(
                      fontSize: 14,
                      color: Color(0xff59748A),
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 15),
                _legendDot(Colors.red, 'Not Started'),
                const SizedBox(width: 10),
                _legendDot(Colors.green, 'Visited'),
                const SizedBox(width: 10),
                _legendDot(Colors.orange, 'Visit In-progress'),
              ],
            ),
          ),

          // ── Map ────────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding:
              const EdgeInsets.only(left: 42, right: 30, bottom: 2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: GoogleMap(
                  onMapCreated: (ctrl) {
                    _mapController = ctrl;
                    if (_mapData != null) _fitCamera();
                  },
                  initialCameraPosition: _initialPosition,
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                  mapToolbarEnabled: false,
                  liteModeEnabled: false,
                  markers: _markers,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ],
    );
  }
}