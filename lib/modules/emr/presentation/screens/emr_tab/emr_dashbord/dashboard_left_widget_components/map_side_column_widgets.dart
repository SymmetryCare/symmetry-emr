import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_announcement_tab_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/emr_announcement_data.dart';

/// The dashboard map as last loaded, kept so coming back shows it at once.
class _TodayMap {
  final ClinicianVisitsMapData data;
  final Set<Marker> markers;
  _TodayMap(this.data, this.markers);
}

class DashboardMapColumnComponents extends StatefulWidget {
  const DashboardMapColumnComponents({super.key});

  @override
  State<DashboardMapColumnComponents> createState() =>
      _DashboardMapColumnComponentsState();
}

class _DashboardMapColumnComponentsState
    extends State<DashboardMapColumnComponents> with EmrTabShown {
  GoogleMapController? _todaysMapController;
  List<ClinicianAlertDataDashboard> _alerts = [];
  bool _alertsLoading = true;
  Set<Marker> _markers = {};
  CameraPosition? _initialPosition;
  Timer? _initialCameraTimer;

  // ── Auto-scroll ─────────────────────────────────────────────────────────────
  final ScrollController _alertsScrollController = ScrollController();
  Timer? _alertsScrollTimer;
  /// Set by the header's pause button; drag release no longer restarts it.
  bool _autoScrollPaused = false;

  static const String _alertsKey = 'dash:alerts';
  static const String _mapKey = 'dash:today-map';

  @override
  int get tabIndex => 0;

  @override
  void onTabShown() {
    // Back on this tab: refresh quietly if the data is getting old.
    if (EmrDataCache.needsRefresh(_alertsKey)) _loadAlerts();
    if (EmrDataCache.needsRefresh(_mapKey)) _loadMapData();
  }

  @override
  void initState() {
    super.initState();
    // Show what was loaded last at once (no skeleton); only the very first
    // load has nothing to show.
    final cachedAlerts = EmrDataCache.peek<List<ClinicianAlertDataDashboard>>(_alertsKey);
    if (cachedAlerts != null) {
      _alerts = announcementsOnly(cachedAlerts);
      _alertsLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _startAutoScroll());
    }
    final cachedMap = EmrDataCache.peek<_TodayMap>(_mapKey);
    if (cachedMap != null) {
      _initialPosition = _startingCamera(cachedMap.data.clinician);
      _markers = cachedMap.markers;
    } else {
      _initialCameraTimer = Timer(const Duration(seconds: 3), _useDefaultCamera);
    }
    if (cachedAlerts == null || EmrDataCache.needsRefresh(_alertsKey)) _loadAlerts();
    if (cachedMap == null || EmrDataCache.needsRefresh(_mapKey)) _loadMapData();
  }

  @override
  void dispose() {
    _initialCameraTimer?.cancel();
    _alertsScrollTimer?.cancel();
    _alertsScrollController.dispose();
    _todaysMapController?.dispose();
    super.dispose();
  }

  // ── Auto-scroll logic ───────────────────────────────────────────────────────

  void _startAutoScroll() {
    _alertsScrollTimer?.cancel();
    if (_alerts.isEmpty || _autoScrollPaused) return;

    const double scrollStep = 0.5;
    const Duration tickInterval = Duration(milliseconds: 16);

    _alertsScrollTimer = Timer.periodic(tickInterval, (_) {
      if (!_alertsScrollController.hasClients) return;

      final max = _alertsScrollController.position.maxScrollExtent;
      final current = _alertsScrollController.offset;

      if (current >= max) {
        _alertsScrollController.jumpTo(0);
      } else {
        _alertsScrollController.jumpTo(current + scrollStep);
      }
    });
  }

  void _toggleAutoScroll() {
    setState(() => _autoScrollPaused = !_autoScrollPaused);
    if (_autoScrollPaused) {
      _alertsScrollTimer?.cancel();
    } else {
      _startAutoScroll();
    }
  }

  // ── Load alerts ─────────────────────────────────────────────────────────────

  Future<void> _loadAlerts() async {
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      // General announcements only; patient alerts are on Today's Visits.
      final data = announcementsOnly(await getClinicianAlerts(context, clinicianId));
      EmrDataCache.put(_alertsKey, data);
      if (mounted) {
        setState(() {
          _alerts = data;
          _alertsLoading = false;
        });
        // Start auto-scroll after list renders
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _startAutoScroll());
      }
    } catch (e) {
      print("Error loading alerts $e");
      if (mounted) setState(() => _alertsLoading = false);
    }
  }
  String get _todayStr => ClinicTime.ymd();
  // ── Load map data ───────────────────────────────────────────────────────────

  CameraPosition _startingCamera(ClinicianLocationData clinician) {
    final lat = clinician.latitude;
    final lng = clinician.longitude;
    if (!lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180 ||
        (lat == 0 && lng == 0)) {
      return EmrMapMarkers.defaultCamera;
    }
    return CameraPosition(
      target: LatLng(lat, lng),
      zoom: EmrMapMarkers.defaultCamera.zoom,
    );
  }

  void _useDefaultCamera() {
    if (mounted && _initialPosition == null) {
      setState(() => _initialPosition = EmrMapMarkers.defaultCamera);
    }
  }

  Future<void> _loadMapData() async {
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      if (!mounted) return;
      final data = await getClinicianTodayMapData(context, clinicianId, _todayStr);
      if (data == null || !mounted) return;
      if (_initialPosition == null) {
        _initialCameraTimer?.cancel();
        setState(() => _initialPosition = _startingCamera(data.clinician));
      }
      final markers = await _buildMarkers(data);
      EmrDataCache.put(_mapKey, _TodayMap(data, markers));
      if (!mounted) return;
      setState(() {
        _markers = markers;
      });
      // Show every patient, not just the area round the clinician.
      EmrMapMarkers.fitPatientsLater(_todaysMapController, markers, padding: 36);
    } catch (e) {
      print("Error loading map data $e");
    } finally {
      _initialCameraTimer?.cancel();
      _useDefaultCamera();
    }
  }

  // ── Markers ─────────────────────────────────────────────────────────────────

  Future<Set<Marker>> _buildMarkers(ClinicianVisitsMapData data) async {
    final Set<Marker> markers = {};
    final Map<String, int> seen = {};

    markers.add(
      Marker(
        markerId: const MarkerId('clinician'),
        position: LatLng(data.clinician.latitude, data.clinician.longitude),
        infoWindow: InfoWindow(title: data.clinician.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueBlue),
      ),
    );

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
          infoWindow: InfoWindow(title: visit.patientName),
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



  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Announcements header ─────────────────────────────────────────────
        Padding(
          padding:  const EdgeInsets.only(top: 10,left: AppPadding.p8,right: AppPadding.p8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0x5C50B5E5),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'Announcements',
                  textAlign: TextAlign.center,
                  style: emrT(13, FontWeight.w600),
                ),
                if (!_alertsLoading && _alerts.isNotEmpty)
                  Positioned(
                    right: 6,
                    child: _AutoScrollToggle(
                      paused: _autoScrollPaused,
                      onTap: _toggleAutoScroll,
                    ),
                  ),
              ],
            ),
          ),
        ),

        // ── Announcement body ────────────────────────────────────────────────
        SizedBox(
          height: AppSize.s210,
          child: EmrLoadSwitch(
            loading: _alertsLoading,
            showBar: false,
            skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 3),
            builder: (_) => _alerts.isEmpty
              ? Center(
                child: Text(
                  'No Announcements found!',
                  style: AllNoDataAvailable.customTextStyle(context),
                ),
              )
              : ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                // Pause on user drag, resume on release
                if (notification
                is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _alertsScrollTimer?.cancel();
                }
                if (notification is ScrollEndNotification &&
                    notification.dragDetails != null) {
                  _startAutoScroll();
                }
                return false;
              },
              child: ListView.separated(
                controller: _alertsScrollController,
                padding:
                const EdgeInsets.fromLTRB(10, 8, 10, 8),
                itemCount: _alerts.length,
                separatorBuilder: (_, __) => Divider(
                  color: Colors.grey.shade200,
                  height: 12,
                  thickness: 1,
                ),
                itemBuilder: (context, index) {
                  final alert = _alerts[index];
                  return Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        alert.alertHeading,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                          height: 1.5,
                        ),
                      ),
                      Text(
                        alert.alertBody,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          height: 1.5,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          ),
        ),

        // ── "Today's Visits" + legend row ───────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            children: [
              Text(
                "Today's Visits",
                style: SearchDropdownConst.customTextStyle(context),
              ),
              const Spacer(),
              _legendDot(Colors.red, 'Not Started'),
              const SizedBox(width: 6),
              _legendDot(Colors.green, 'Visited'),
              const SizedBox(width: 6),
              _legendDot(Colors.orange, 'Visit In-progress'),
            ],
          ),
        ),

        // ── Map ──────────────────────────────────────────────────────────────
        Expanded(
          child: Stack(
            children: [
              if (_initialPosition case final position?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: GoogleMap(
                      onMapCreated: (ctrl) {
                        _todaysMapController = ctrl;
                        // Cached markers are already here on a return visit.
                        EmrMapMarkers.fitPatientsLater(ctrl, _markers, padding: 36);
                      },
                      initialCameraPosition: position,
                      myLocationEnabled: false,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      liteModeEnabled: true,
                      markers: _markers,
                    ),
                  ),
                ),
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => context
                      .read<EMRNavigationController>()
                      .openMap(),
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration:
          BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}

/// Pause / play for the scrolling announcements, so a phone number or a
/// schedule can be read or copied down.
class _AutoScrollToggle extends StatelessWidget {
  const _AutoScrollToggle({required this.paused, required this.onTap});
  final bool paused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: paused ? 'Resume scrolling' : 'Pause scrolling',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EmrC.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  size: 14,
                  color: EmrC.brand,
                ),
                const SizedBox(width: 3),
                Text(paused ? 'Play' : 'Pause', style: emrT(10, FontWeight.w600, EmrC.brand)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
