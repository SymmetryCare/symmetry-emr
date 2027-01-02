import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/waiting_for_signature.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/request_clinician_dialog.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/missed_visit_summary.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_details_alerts_section.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:convert';
import 'dart:math';

import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_quiet_refresh.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:symmetry_emr/app/constants/app_config.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_details_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/caledner_details_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/pending_forms_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_calender_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/discharge_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/miss_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/recert_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/reschedule_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/view_start_visit.dart';

class VisitDetailsScreen extends StatefulWidget {
  final int visitId;

  /// The top bar's back arrow. Default: close the calendar's Visit Details.
  final VoidCallback? onBack;
  const VisitDetailsScreen({super.key, required this.visitId, this.onBack});

  @override
  State<VisitDetailsScreen> createState() => _VisitDetailsScreenState();
}

class _VisitDetailsScreenState
    extends State<VisitDetailsScreen> with EmrQuietRefresh {
  int _selectedTab = 0;

  GoogleMapController? _todaysMapController;
  PatientVisitCalenderDetailsData? _visitData;
  bool _isLoading = true;

  // ── Map state ─────────────────────────────────────────────────────────────
  LatLng? _employeeLatLng;
  LatLng? _patientLatLng;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _mapReady = false;
  bool _mapRouteLoading = false;

  static const _initialPosition = CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 12,
  );

  // ── Hardcoded placeholder values (until API returns these fields) ──────────
  final String _remainingFrequency = '--';

  @override
  void initState() {
    super.initState();
    _loadVisitData();
  }

  @override
  void dispose() {
    _todaysMapController?.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) {
    try {
      final cleaned = hex.replaceAll('#', '');
      return Color(int.parse('FF$cleaned', radix: 16));
    } catch (_) {
      return Colors.blueGrey;
    }
  }

  // ── Load visit data then trigger map ──────────────────────────────────────
  /// The visit again, without a loader: its type, date or status may have
  /// changed (see [EmrQuietRefresh]). The map reloads only for a new address.
  @override
  Future<void> onQuietRefresh() async {
    if (_isLoading) return;
    final data = await getPatientVisitCalenderDetails(context, widget.visitId);
    if (!mounted || data == null) return;
    final moved = data.patient.address != (_patient?.address ?? '');
    setState(() => _visitData = data);
    if (moved) await _loadMapRoute();
  }

  Future<void> _loadVisitData() async {
    final data = await getPatientVisitCalenderDetails(context, widget.visitId);
    if (mounted) {
      setState(() {
        _visitData = data;
        _isLoading = false;
        _mapRouteLoading = true;
      });
      await _loadMapRoute();
    }
  }

  // ── Geocode address string → LatLng ───────────────────────────────────────
  Future<LatLng?> _geocodeAddress(String address) async {
    if (address.isEmpty) return null;
    final encoded = Uri.encodeComponent(address);
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/geocode/json'
          '?address=$encoded&key=${AppConfig.googleApiKey}',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'OK') {
          final loc = body['results'][0]['geometry']['location'];
          return LatLng(
            (loc['lat'] as num).toDouble(),
            (loc['lng'] as num).toDouble(),
          );
        }
      }
    } catch (e) {
      print('Geocode error: $e');
    }
    return null;
  }

  // ── Fetch driving route polyline via Directions API ───────────────────────
  Future<List<LatLng>> _getRoutePolyline(LatLng origin, LatLng dest) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${origin.latitude},${origin.longitude}'
          '&destination=${dest.latitude},${dest.longitude}'
          '&mode=driving'
          '&key=${AppConfig.googleApiKey}',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'OK') {
          final encoded =
          body['routes'][0]['overview_polyline']['points'] as String;
          return _decodePolyline(encoded);
        }
      }
    } catch (e) {
      print('Directions error: $e');
    }
    return [];
  }

  // ── Decode Google encoded polyline ────────────────────────────────────────
  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    int lat = 0, lng = 0;
    while (index < encoded.length) {
      int shift = 0, result = 0, b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  // ── Build markers + polyline on map ───────────────────────────────────────
  // FIX: patient marker now renders independently of employee location.
  // Previously this bailed out entirely whenever _employeeLatLng was null
  // (which is always, since we no longer geocode a clinician address),
  // so the map never showed anything and _mapRouteLoading never cleared.
  Future<void> _buildMapRoute() async {
    if (_patientLatLng == null) {
      if (mounted) setState(() => _mapRouteLoading = false);
      return;
    }

    final patientMarker = Marker(
      markerId: const MarkerId('patient'),
      position: _patientLatLng!,
      infoWindow: InfoWindow(
        title: _patient?.name.isNotEmpty == true ? _patient!.name : 'Patient',
        snippet: _patient?.address ?? '',
      ),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
    );

    final Set<Marker> markers = {patientMarker};
    Set<Polyline> polylines = {};

    if (_employeeLatLng != null) {
      final routePoints =
      await _getRoutePolyline(_employeeLatLng!, _patientLatLng!);

      final firstClinician = (_visitData?.clinicians.isNotEmpty == true)
          ? _visitData!.clinicians.first
          : null;

      markers.add(Marker(
        markerId: const MarkerId('employee'),
        position: _employeeLatLng!,
        infoWindow: InfoWindow(
          title: firstClinician?.name ?? 'Clinician',
          snippet: firstClinician?.phone ?? '',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ));

      polylines = {
        Polyline(
          polylineId: const PolylineId('route'),
          points: routePoints,
          color: ColorManager.blueprime,
          width: 4,
        ),
      };
    }

    if (mounted) {
      setState(() {
        _markers = markers;
        _polylines = polylines;
        _mapRouteLoading = false;
      });
    }

    if (_mapReady && _todaysMapController != null) {
      _fitToMarkers(markers);
    }
  }

  // ── Fit camera to show marker(s) ───────────────────────────────────────────
  // Handles the single-marker (patient only) case as well as the two-marker
  // (patient + employee) case.
  void _fitToMarkers(Set<Marker> markers) {
    if (markers.isEmpty) return;

    if (markers.length == 1) {
      _todaysMapController!.animateCamera(
        CameraUpdate.newLatLngZoom(markers.first.position, 14),
      );
      return;
    }

    if (_employeeLatLng == null || _patientLatLng == null) return;
    final southWest = LatLng(
      min(_employeeLatLng!.latitude, _patientLatLng!.latitude),
      min(_employeeLatLng!.longitude, _patientLatLng!.longitude),
    );
    final northEast = LatLng(
      max(_employeeLatLng!.latitude, _patientLatLng!.latitude),
      max(_employeeLatLng!.longitude, _patientLatLng!.longitude),
    );
    _todaysMapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: southWest, northeast: northEast),
        80,
      ),
    );
  }

  // ── Geocode patient address only (clinician address no longer in response) ─
  Future<void> _loadMapRoute() async {
    final patientAddress = _visitData?.patient.address ?? '';
    _patientLatLng = await _geocodeAddress(patientAddress);

    // No clinician address field currently in the API response.
    // If a clinician-location endpoint becomes available, geocode it here
    // and assign to _employeeLatLng to re-enable the route/polyline.
    _employeeLatLng = null;

    await _buildMapRoute();
  }

  // ── Open destination in Google Maps ───────────────────────────────────────
  Future<void> _openInGoogleMaps() async {
    if (_patientLatLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location data not available yet.')),
      );
      return;
    }
    final destination =
        '${_patientLatLng!.latitude},${_patientLatLng!.longitude}';
    final webUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
          '&destination=$destination'
          '&travelmode=driving',
    );
    try {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      print('Could not open Google Maps: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps.')),
        );
      }
    }
  }

  // ── Derived helpers ───────────────────────────────────────────────────────

  PatientCalenderDetailsData? get _patient => _visitData?.patient;
  VisitCalenderDetailsData? get _visit => _visitData?.visit;
  EpisodeCalenderDetailsData? get _episode => _visitData?.episode;

  String get _initials {
    final parts = (_patient?.name ?? '').trim().split(' ');
    final first = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0][0] : '';
    final last = parts.length > 1 && parts.last.isNotEmpty ? parts.last[0] : '';
    return '$first$last'.toUpperCase();
  }

  String get _formattedDateFrom {
    if (_visit == null || _visit!.visitDateFrom.isEmpty) return '--';
    final dt = ClinicTime.parse(_visit!.visitDateFrom);
    if (dt == null) return _visit!.visitDateFrom;
    return '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : dt.hour == 0 ? 12 : dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  String get _formattedTimeRange {
    if (_visit == null) return '--';
    final from = ClinicTime.parse(_visit!.visitDateFrom);
    final to = ClinicTime.parse(_visit!.visitDateTo);
    if (from == null || to == null) return '--';
    return '${_formatTime(from)}-${_formatTime(to)}';
  }

  String get _dayLabel {
    if (_visit == null || _visit!.visitDateFrom.isEmpty) return '';
    final dt = ClinicTime.parse(_visit!.visitDateFrom);
    if (dt == null) return '';
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[dt.weekday - 1];
  }

  String get _dob {
    final raw = _patient?.dateOfBirth ?? '';
    if (raw.isEmpty) return '--';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return '--';
    final age = _patient?.age ?? (DateTime.now().year - dt.year);
    return 'DOB: ${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year} · ${age}y';
  }

  String get _chapterEpisode {
    if (_episode == null) return '--';
    final from = DateTime.tryParse(_episode!.episodeFrom);
    final to = DateTime.tryParse(_episode!.episodeTo);
    String fromStr = from != null
        ? '${from.month.toString().padLeft(2, '0')}/${from.day.toString().padLeft(2, '0')}/${from.year}'
        : '--';
    String toStr = to != null
        ? '${to.month.toString().padLeft(2, '0')}/${to.day.toString().padLeft(2, '0')}/${to.year}'
        : '--';
    return 'Ch ${_episode!.chartNumber} Ep ${_episode!.episodeNumber}: $fromStr - $toStr';
  }

  String get _visitStatusBadge {
    if (_visit?.isCompleted == true) return 'Completed';
    if (_visit?.isMissed == true) return 'Missed';
    if (_visit?.onWay == true) return 'On Way';
    if (_visit?.isRescheduled == true) return 'Rescheduled';
    return '';
  }

  Color get _visitStatusColor {
    if (_visit?.isCompleted == true) return Colors.green;
    if (_visit?.isMissed == true) return Colors.red;
    if (_visit?.onWay == true) return ColorManager.blueprime;
    if (_visit?.isRescheduled == true) return Colors.orange;
    return Colors.grey;
  }

  // ── Lock actions once visit is completed ──────────────────────────────────
  // Drives the disabled state of Start Visit / Reschedule / Miss Visit below
  // the map — once a visit is completed, none of those actions apply anymore.
  bool get _isVisitCompleted => _visit?.isCompleted == true;

  // Held until its Physician Order is signed (task 3.3): no clinician and no
  // Start Visit until then.
  bool get _isWaitingForSignature => _visit?.waitingForSignature == true;

  // ── Selected clinician (driven by the discipline tab) ───────────────────
  // NOTE: The `visit` object from the API is not per-clinician — date/time,
  // isCompleted/isMissed/onWay/inZone, and visit_charge are shared across
  // the whole visit. Switching tabs will correctly change the discipline
  // label (OT/RN), but the status/date/time will look identical for every
  // clinician until the backend adds per-clinician fields.
  ClinicianCalenderDetailsData? get _selectedClinician {
    final list = _visitData?.clinicians;
    if (list == null || list.isEmpty) return null;
    if (_selectedTab < 0 || _selectedTab >= list.length) return list.first;
    return list[_selectedTab];
  }

  String get _selectedTypeLabel {
    final abbr = _selectedClinician?.employeeTypeAbbreviation ?? '';
    return abbr.isNotEmpty ? abbr : 'Therapist';
  }

  // ── Clinicians matching the currently selected discipline tab ────────────
  // e.g. tab = OT -> only clinician(s) whose employeeTypeAbbreviation == OT
  // are shown in the "Clinician's :" list below. Switching tabs updates this.
  List<ClinicianCalenderDetailsData> get _tabClinicians {
    final list = _visitData?.clinicians ?? [];
    final selectedType = _selectedClinician?.employeeTypeAbbreviation ?? '';
    return list
        .where((c) => c.employeeTypeAbbreviation == selectedType)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          const Divider(thickness: 1),

          // ── Top Bar ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
            child: Row(children: [
              InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                onTap: widget.onBack ??
                    () => context.read<EMRNavigationController>().closeVisit(),
                child: const Icon(Icons.arrow_back_outlined,
                    size: 16, color: Colors.black87),
              ),
              const SizedBox(width: 8),
              const Text('Visit Details',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87)),
            ]),
          ),

          const SizedBox(height: 10),

          // While the visit loads: skeleton + blue progress line (RIS
          // style); the top bar stays live so Back works meanwhile.
          Expanded(
            child: EmrLoadSwitch(
              loading: _isLoading,
              skeleton: const EmrVisitDetailsShimmer(),
              builder: (context) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── LEFT PANEL ─────────────────────────────────────────────
                Expanded(
                  flex: 6,
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context)
                        .copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(left: 40, right: 20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // ── Patient Info Row ──────────────────────────
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [

                                  // col 1 — Avatar + Name / Diagnosis / MRN / DOB
                                  Expanded(
                                    flex: 3,
                                    child: Row(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                        children: [
                                          ClipOval(
                                            child: (_patient?.imageUrl ?? '').isNotEmpty
                                                ? EmrFadeInImage(
                                              url: _patient!.imageUrl,
                                              size: 44,
                                              error: CircleAvatar(
                                                radius: 22,
                                                backgroundColor: Colors.transparent,
                                                child: Image.asset('images/profilepic.png'),
                                              ),
                                            )
                                                : CircleAvatar(
                                              radius: 22,
                                              backgroundColor: Colors.transparent,
                                              child: Image.asset('images/profilepic.png'),
                                            ),
                                          ),
                                          const SizedBox(width: AppSize.s10),
                                          Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                      _patient?.name.isNotEmpty == true
                                                          ? _patient!.name
                                                          : '--',
                                                      style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                          FontWeight.w700)),
                                                  const SizedBox(
                                                      height: AppSize.s5),
                                                  Text(
                                                      _patient?.diagnosisName
                                                          .isNotEmpty ==
                                                          true
                                                          ? _patient!.diagnosisName
                                                          : '--',
                                                      style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors
                                                              .grey.shade600)),
                                                  const SizedBox(
                                                      height: AppSize.s8),
                                                  Text(
                                                      'MRN# ${_patient?.MRN ?? '--'}',
                                                      style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors
                                                              .grey.shade500)),
                                                  const SizedBox(
                                                      height: AppSize.s8),
                                                  Text(_dob,
                                                      style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors
                                                              .grey.shade500)),
                                                ]),
                                          ),
                                        ]),
                                  ),

                                  // col 2 — Clinician type badges (all clinicians)
                                  Expanded(
                                    flex: 3,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: _visitData?.clinicians
                                          .where((c) =>
                                      c.employeeTypeAbbreviation.isNotEmpty)
                                          .map((c) => _Badge(
                                        type: c.employeeTypeAbbreviation,
                                        bgColor: _hexToColor(
                                            c.employeeTypeColor),
                                      ))
                                          .toList() ??
                                          [],
                                    ),
                                  ),
                                  // col 3 — Phone Number
                                  Expanded(
                                    flex: 2,
                                    child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text('Phone Number :',
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey.shade500)),
                                          const SizedBox(height: 3),
                                          Text(
                                              _patient?.phone.isNotEmpty ==
                                                  true
                                                  ? _patient!.phone
                                                  : '--',
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600)),
                                        ]),
                                  ),

                                  // col 4 — Date + Time
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(_formattedDateFrom,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600)),
                                          const SizedBox(height: 2),
                                          Text(_formattedTimeRange,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600)),
                                        ]),
                                  ),
                                ]),

                            const SizedBox(height: 20),

                            // ── Address / Zip / $Charge / ChEp / InZone / Chat ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Address
                                Flexible(
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.location_on,
                                            size: 13,
                                            color: ColorManager.blueprime),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                              _patient?.address.isNotEmpty ==
                                                  true
                                                  ? _patient!.address
                                                  : 'No address on file',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600)),
                                        ),
                                      ]),
                                ),
                                const SizedBox(width: 8),
                                // Zone
                                if (_patient?.zoneName != null)
                                  Text('Zone: ${_patient!.zoneName}',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600)),
                                const SizedBox(width: 8),
                                // ── Visit Charge ──────────────────────────
                                Text(
                                  '\$${_visit?.visitCharge.toStringAsFixed(2) ?? '--'}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: ColorManager.blueprime,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 8),
                                // ── Chapter / Episode ─────────────────────
                                Text(
                                  _chapterEpisode,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: ColorManager.blueprime,
                                      fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(width: 8),
                                // In Zone
                                Text(
                                    _visit?.inZone == true
                                        ? 'In Zone'
                                        : 'Out of Zone',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: _visit?.inZone == true
                                            ? Colors.green.shade700
                                            : Colors.red.shade700,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {},
                                  child: Image.asset(
                                    'images/emr_clinician/patient_chat.png',
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),
                            Divider(color: Colors.grey.shade200, height: 1),

                            // ── Discipline Tabs (one per clinician) ───────
                            // Tapping a tab now updates _selectedTab, which
                            // drives _selectedClinician / _selectedTypeLabel
                            // / _tabClinicians below (used in the "Today's
                            // Visit" note label and the "Clinician's :" list).
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                  _visitData?.clinicians.length ?? 1,
                                      (i) {
                                    final c = _visitData?.clinicians.isNotEmpty == true
                                        ? _visitData!.clinicians[i]
                                        : null;
                                    final active = _selectedTab == i;
                                    final label = c?.employeeTypeAbbreviation.isNotEmpty == true
                                        ? c!.employeeTypeAbbreviation
                                        : 'PT';
                                    return InkWell(
                                      splashColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      onTap: () =>
                                          setState(() => _selectedTab = i),
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 28, vertical: 10),
                                        decoration: BoxDecoration(
                                          border: Border(
                                              bottom: BorderSide(
                                                color: active
                                                    ? ColorManager.blueprime
                                                    : Colors.transparent,
                                                width: 2,
                                              )),
                                        ),
                                        child: Text(label,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: active
                                                  ? FontWeight.w700
                                                  : FontWeight.normal,
                                              color: active
                                                  ? ColorManager.blueprime
                                                  : Colors.grey.shade500,
                                            )),
                                      ),
                                    );
                                  }),
                            ),

                            const SizedBox(height: 10),

                            // ── Remaining Frequency ───────────────────────
                            // Still a placeholder — API has no per-clinician
                            // frequency field yet.
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(fontSize: 11, color: Colors.black87),
                                children: [
                                  const TextSpan(
                                    text: 'Remaining Frequency: ',
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  TextSpan(
                                    text: _remainingFrequency,
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w400),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // ── Today / Last / Next Visit ─────────────────
                            // noteLabel now uses _selectedTypeLabel so it
                            // updates when the OT/RN tab is switched.
                            // date/time/badge remain visit-level (shared
                            // across clinicians) until the API exposes
                            // per-clinician status.
                            Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                      child: _VisitBlock(
                                        key: ValueKey(_selectedTab),
                                        title: "Today's Visit",
                                        noteLabel:
                                            visitTypeLabel(_visit?.visitTypeName ?? '', _selectedTypeLabel),
                                        date: _formattedDateFrom,
                                        time: _formattedTimeRange,
                                        dayLabel: _dayLabel,
                                        badge: _visitStatusBadge.isNotEmpty
                                            ? _visitStatusBadge
                                            : null,
                                        badgeColor: _visitStatusColor,
                                      )),
                                  const Expanded(
                                    child: SizedBox(),
                                  ),
                                  const Expanded(
                                    child: SizedBox(),
                                  ),
                                ]),

                            if (_visitData?.missedVisit case final MissedVisitInfo missed) ...[
                              const SizedBox(height: 16),
                              MissedVisitSummary(info: missed),
                            ],

                            const SizedBox(height: 16),

                            // ── Clinician's ───────────────────────────────
                            // Filtered by the currently selected discipline
                            // tab — switching tabs (OT/RN/PT...) shows only
                            // the clinician(s) of that type. Falls back to
                            // "No clinician assigned" when there's no match.
                            const Text("Clinician's :",
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 10),

                            // The cards wrap onto more lines when they don't
                            // fit beside the button (a bare Wrap in a Row has
                            // no width limit and overflowed).
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              if (_tabClinicians.isNotEmpty)
                                Expanded(
                                    child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _tabClinicians
                                      .map((c) => ClinicianCard(
                                    name: c.name,
                                    initials: c.name.isNotEmpty
                                        ? c.name[0].toUpperCase()
                                        : '--',
                                    imgUrl: c.imageUrl,
                                    abbreviation:
                                    c.employeeTypeAbbreviation,
                                    badgeColor: _hexToColor(
                                        c.employeeTypeColor),
                                  ))
                                      .toList(),
                                ))
                              else
                                Expanded(
                                    child: _isWaitingForSignature
                                        ? const WaitingForSignatureNote()
                                        : Text('No clinician assigned',
                                    style: AllNoDataAvailable.customTextStyle(context))),
                              // Nobody is asked before the signature.
                              if (!_isWaitingForSignature) ...[
                                const SizedBox(width: 12),
                                RequestClinicianButton(
                                  visitId: widget.visitId,
                                  discipline: _selectedClinician?.employeeTypeAbbreviation,
                                ),
                              ],
                            ]),

                            const SizedBox(height: 16),
                            Divider(color: Colors.grey.shade200, height: 1),
                            const SizedBox(height: 12),

                            // ── Alerts + Add Alert ────────────────────────
                            VisitDetailsAlertsSection(
                              visitId: widget.visitId,
                              patientId: _visitData?.patient.ptId,
                              episodeId: _visitData?.episode.episodeId,
                              disciplineIds: [
                                for (final c in _visitData?.clinicians ?? const <ClinicianCalenderDetailsData>[])
                                  c.employeeTypeId,
                              ],
                            ),
                            Divider(color: Colors.grey.shade200, height: 1),
                            const SizedBox(height: 12),

                          ]),
                    ),
                  ),
                ),

                // ── RIGHT PANEL ────────────────────────────────────────────
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.only(right: 40, left: 10),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 300,
                          width: double.infinity,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                GoogleMap(
                                  onMapCreated: (ctrl) {
                                    _todaysMapController = ctrl;
                                    setState(() => _mapReady = true);
                                    if (!_mapRouteLoading) _fitToMarkers(_markers);
                                  },
                                  initialCameraPosition: _initialPosition,
                                  myLocationEnabled: false,
                                  myLocationButtonEnabled: false,
                                  zoomControlsEnabled: false,
                                  mapToolbarEnabled: false,
                                  liteModeEnabled: true,
                                  markers: _markers,
                                  polylines: _polylines,
                                ),
                                if (_mapRouteLoading)
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: 0.85,
                                      child: EmrLoadSwitch(
                                        loading: true,
                                        skeleton: const EmrPanelShimmer(kind: EmrSkeleton.block, padding: EdgeInsets.zero),
                                        builder: (_) => const SizedBox(),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: GestureDetector(
                                    onTap: _openInGoogleMaps,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                            Colors.black.withOpacity(0.15),
                                            blurRadius: 4,
                                          )
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.open_in_new,
                                              size: 11,
                                              color: ColorManager.blueprime),
                                          const SizedBox(width: 4),
                                          Text('Open in Maps',
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: ColorManager.blueprime,
                                                  fontWeight: FontWeight.w500)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding:
                          const EdgeInsets.symmetric(horizontal: 40),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [

                              // ── Start Visit ──────────────────────────────
                              // Disabled once the visit is Completed.
                              InkWell(
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: _isVisitCompleted || _isWaitingForSignature
                                    ? null
                                    : () => _showStartVisit(
                                    _visitData!.visit.visitId),
                                child: _actionItem(
                                  Icons.play_arrow_outlined,
                                  "Start Visit",
                                  ColorManager.blueprime,
                                  disabled: _isVisitCompleted || _isWaitingForSignature,
                                ),
                              ),

                              // ── Reschedule ────────────────────────────────
                              // Disabled once the visit is Completed.
                              InkWell(
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: _isVisitCompleted
                                    ? null
                                    : () => showDialog(
                                  context: context,
                                  builder: (_) =>
                                      RescheduleVisitTodaysVisit(
                                          visitId: _visitData!.visit.visitId),
                                ),
                                child: _actionItem(
                                  Icons.event_available_outlined,
                                  "Reschedule",
                                  ColorManager.blueprime,
                                  disabled: _isVisitCompleted,
                                ),
                              ),

                              // ── Miss Visit ────────────────────────────────
                              // Disabled once the visit is Completed.
                              InkWell(
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                onTap: _isVisitCompleted
                                    ? null
                                    : () => showDialog(
                                  context: context,
                                  builder: (_) => MissVisitTodaysVisit(
                                    visitId: _visitData!.visit.visitId,
                                    ptId: _visitData!.patient.ptId,
                                  ),
                                ),
                                child: _actionItem(
                                  Icons.block_flipped,
                                  "Miss Visit",
                                  Colors.red,
                                  disabled: _isVisitCompleted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ]),
      ),
    );
  }
  void _showStartVisit(int visitID) {
    // FIX: compute the future once per call instead of inline inside the
    // dialog's builder, which re-fires the API call on every rebuild of
    // the dialog.
    final Future<VisitPrefillByIdModel> visitPrefillFuture =
    getVisitDataUsingVisitId(context: context, visitId: visitID);
    showDialog<bool>(
      context: context,
      builder: (_) =>  //PendingReviewFormPopup()
      FutureBuilder<VisitPrefillByIdModel>(
        future: visitPrefillFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const EmrDialogLoading(width: 400, height: 420, kind: EmrSkeleton.lines, count: 5);
          }
          if (!snapshot.hasData || snapshot.hasError) {
            return Center(
              child: Text(
                'Failed to load visit data',
                style: TextStyle(color: Colors.grey.shade500),
              ),
            );
          }
          return
            snapshot.data!.pendingAssistantFormIds.isNotEmpty ?
            PendingReviewFormPopup(
              visitId: snapshot.data!.visitId,
              patientId:snapshot.data!.ptId,
              visitData: snapshot.data!,
              isLastEpisode: snapshot.data!.isSecoundLastEpisodeVisit ?? false,):
            snapshot.data!.episodeTriggerType == "CALENDAR"?
            snapshot.data!.remainingVisitsCount > 2 ?
            RecertFormDialog(
              visitId:  snapshot.data!.visitId,
              visitData:  snapshot.data!,):
            DischargeVisitTypePopup(
              visitData: snapshot.data!,
              onNevigate: () {
                showDialog(context: context,
                    builder: (_) =>
                        ViewStartVisit(
                          visitData: snapshot.data!,
                          onRefresh: (){},
                        ));
              },):
            snapshot.data!.isSecoundLastEpisodeVisit == true
                || snapshot.data!.episodeTriggerType == "POSITION"?
            DischargeVisitTypePopup(
              visitData: snapshot.data!,
              onNevigate: () {
                showDialog(context: context,
                    builder: (_) =>
                        ViewStartVisit(
                          visitData: snapshot.data!,
                          onRefresh: (){},
                        ));
              },):
            ViewStartVisit(
              visitData: snapshot.data!,
              onRefresh: () {},
            );
        },
      ),
    );
  }

  // ── Action item icon+label pair ────────────────────────────────────────────
  // `disabled` greys out the icon and label; used to visually lock actions
  // once the visit is Completed (see _isVisitCompleted).
  Widget _actionItem(IconData icon, String label, Color color, {bool disabled = false}) {
    final displayColor = disabled ? Colors.grey.shade400 : color;
    return Column(
      children: [
        Icon(icon, size: 18, color: displayColor),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, color: displayColor)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper widgets
// ─────────────────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String type;
  final Color bgColor;

  const _Badge({required this.type, required this.bgColor});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
        color: bgColor, borderRadius: BorderRadius.circular(4)),
    child: Text(type,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: Colors.white)),
  );
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4)),
    child: Text(label,
        style: TextStyle(
            fontSize: 8, fontWeight: FontWeight.w800, color: color)),
  );
}

class _VisitBlock extends StatelessWidget {
  final String title, noteLabel, date, time;
  final String? badge;
  final Color badgeColor;
  final String? dayLabel;

  const _VisitBlock({
    super.key,
    required this.title,
    required this.noteLabel,
    required this.date,
    required this.time,
    this.badge,
    required this.badgeColor,
    this.dayLabel,
  });

  @override
  Widget build(BuildContext context) {
    String dateTimeText = '--';
    if (date != '--' || time != '--') {
      final parts = <String>[];
      if (dayLabel != null && dayLabel!.isNotEmpty) parts.add(dayLabel!);
      if (date != '--') parts.add(date);
      dateTimeText = parts.join(' | ');
      if (time != '--') dateTimeText += '  $time';
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Row(children: [
        Flexible(
            child: Text(noteLabel,
                style: TextStyle(
                  fontSize: 11,
                  color: badge != null
                      ? Colors.blue.shade500
                      : Colors.grey.shade600,
                ))),
        if (badge != null && badge!.isNotEmpty) ...[
          const SizedBox(width: 10),
          Text(badge!,
              style: TextStyle(
                  fontSize: 9,
                  color: badgeColor,
                  fontWeight: FontWeight.w600)),
        ],
      ]),
      const SizedBox(height: 4),
      Text(
        dateTimeText,
        style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500),
      ),
    ]);
  }
}

class ClinicianCard extends StatelessWidget {
  final String name, initials, imgUrl, abbreviation;
  final Color badgeColor;

  const ClinicianCard({
    super.key,
    required this.name,
    required this.initials,
    required this.imgUrl,
    this.badgeColor = Colors.blueGrey,
    required this.abbreviation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ClinicalAvatarWithBadge(
          name: name,
          badgeText: abbreviation,
          badgeColor: badgeColor,
          circleImage: imgUrl,
        ),
        const SizedBox(width: 8),
        Text(name,
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, height: 1.4)),
        const SizedBox(width: 10),
        Image.asset(
          'images/emr_clinician/patient_chat.png',
        ),
      ]),
    );
  }
}

class _AlertBlock extends StatelessWidget {
  final String title, body;
  const _AlertBlock({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(body, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
    ]);
  }
}