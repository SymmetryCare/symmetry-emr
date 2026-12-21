import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_route_planner.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/route_schedule.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/route_plan_manager.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_calender_screen.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:math' as Math;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'package:symmetry_emr/app/constants/app_config.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/emr_announcement_data.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_announcement_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/edit_details_popup.dart';

/// The map for one day as last loaded, kept so coming back shows it at once.
class _MapSnapshot {
  final ClinicianVisitsMapData data;
  final Set<Marker> markers;
  _MapSnapshot(this.data, this.markers);
}

class MapView extends StatefulWidget {
  final List<ClinicianCalendarVisitData> visits;

  /// True while the visits of the day on screen are still being loaded.
  final bool loadingVisits;

  /// Keeps the shown date across Calendar <-> Map.
  final EmrCalendarNav? nav;

  /// The day now on screen, so the screen can load its visits (once).
  final void Function(DateTime from, DateTime to)? onRangeChanged;

  /// Reloads the visits after Optimize Routes saved new times.
  final VoidCallback? onRefresh;

  const MapView({super.key, required this.visits, this.loadingVisits = false, this.nav, this.onRangeChanged, this.onRefresh});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final ScrollController _horizontalScrollController = ScrollController();

  // ── Date nav ──────────────────────────────────────────────────────────────
  bool _isMonth = false;
  // FIX: strip time-of-day so _currentDate is always a clean midnight-anchored
  // date. DateTime.now() otherwise carries the current hour/min/sec, which
  // isn't wrong by itself, but keeping it normalized avoids any accidental
  // time-of-day leaking into date comparisons elsewhere.
  // This also defines the DEFAULT selected date as "today" on first load.
  DateTime _currentDate = DateUtils.dateOnly(ClinicTime.now());
  final GlobalKey _datePillKey = GlobalKey();

  // ── Map ───────────────────────────────────────────────────────────────────
  GoogleMapController? _mapController;
  ClinicianVisitsMapData? _mapData;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _loadingMap = false;
  bool _optimising = false;

  // ✅ FIX: GoogleMap (and the embedded directions iframe) on Flutter Web is
  // a native DOM platform view — it sits OUTSIDE Flutter's own widget/hit-test
  // tree. A `showDialog` barrier only blocks Flutter-side hit-testing, so
  // wheel/scroll/click events over the map area still reach that DOM element
  // underneath the dialog. That's why opening the "Edit Details" popup over
  // the map let scroll events zoom the map in/out instead of hitting the
  // dropdown inside the dialog. This flag is flipped true right before any
  // dialog is shown on top of the map, and back to false once it closes —
  // it's used below to both IgnorePointer the map/iframe AND disable the
  // GoogleMap's own gesture flags (belt-and-suspenders, since some renderers
  // still let native wheel events through even under IgnorePointer).
  bool _mapInteractionLocked = false;

  // Tracks the visitId of the nearest stop that "Optimise Routes" is
  // currently routing to, so its marker can be drawn highlighted on the map.
  // Cleared whenever map data reloads (new date selected, etc.) so a stale
  // highlight never survives past its own route.
  int? _routeDestinationVisitId;

  // "Optimise Routes": the day's visits still to do in the order A* found
  // shortest from the clinician's start, and that plan. Empty until tapped;
  // cleared on every reload.
  List<VisitMapData> _routeOrder = const [];
  RoutePlan? _routePlan;

  /// Visit ids of a route just applied, in driving order: drawn again once
  /// the day reloads with the saved times (the reload clears the route).
  List<int>? _redrawRouteAfterLoad;

  // Visits whose time the clinician locked (or unlocked) here, until the
  // data is reloaded with it. Optimize Routes keeps a locked visit's time.
  final Map<int, bool> _lockOverrides = {};
  final Set<int> _lockBusy = {};

  /// The optimised route's extent; the map zooms to it when it is drawn.
  LatLngBounds? _routeBounds;

  // google_maps_flutter_web doesn't reliably repaint polylines added AFTER
  // the map is first built (markers update fine, polylines don't) — so we
  // force a full GoogleMap remount whenever the route changes by bumping
  // this and keying the widget to it. onMapCreated re-fires harmlessly and
  // re-centers on the same clinician position, so nothing else is lost.
  int _routeVersion = 0;

  // Only true once the person taps "Optimise Routes" — before that we show
  // the native map with the custom highlighted/numbered visit pins; after,
  // we switch to Google's embedded Directions view for the real road route
  // (see _buildEmbeddedDirections() for why that switch is necessary).
  bool _showEmbeddedRoute = false;

  // True while the embedded Directions <iframe> is loading its content —
  // there's a real gap between the widget swapping in and Google's page
  // actually rendering, which otherwise looks like a blank/white flash.
  bool _embedLoading = false;

  // ✅ FIX: direct reference to the currently active embedded-directions
  // iframe DOM element. IgnorePointer (Flutter-side) does NOT reliably
  // disable pointer events on this iframe once "Optimise Routes" swaps the
  // native GoogleMap for the embedded Directions view — same root cause as
  // the GoogleMap note above (platform views sit outside Flutter's
  // hit-test tree), but here there's no gesture-flag equivalent to fall
  // back on since it's a bare iframe (GoogleMap has
  // zoomGesturesEnabled/scrollGesturesEnabled/etc., iframe has nothing).
  // That's why the Edit Details popup worked fine over the native map
  // (gesture flags kicked in) but not after Optimise Routes swapped in the
  // iframe (nothing to disable it). We toggle CSS pointer-events on this
  // DOM node directly whenever a dialog opens/closes over the map — see
  // _showPatientPopup().
  html.IFrameElement? _activeRouteIframe;

  static const _fallbackPosition = CameraPosition(
    target: LatLng(37.7749, -122.4194),
    zoom: 12,
  );

  // ── Marker / legend colours by visitStatus ────────────────────────────────
  static const _colorNotStarted = Color(0xFFE53935); // red
  static const _colorInProgress = Color(0xFFFB8C00); // orange
  static const _colorVisited    = Color(0xFF43A047); // green

  Color _statusColor(String status) {
    switch (status) {
      case 'VISITED':     return _colorVisited;
      case 'IN_PROGRESS': return _colorInProgress;
      case 'NOT_STARTED':
      default:            return _colorNotStarted;
    }
  }

  // ── Card toggle ───────────────────────────────────────────────────────────
  List<bool> _showNotes = [];

  // ── Date helpers ──────────────────────────────────────────────────────────
  String _mName(int m) => const [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ][m];

  String get _dayLabel =>
      '${_currentDate.day} ${_mName(_currentDate.month)} ${_currentDate.year}';
  String get _monthLabel =>
      '${_mName(_currentDate.month)} ${_currentDate.year}';

  // Formats _currentDate as YYYY-MM-DD for the API call — the backend
  // expects a plain date string, not a DateTime object.
  String get _selectedDateStr => ClinicTime.ymd(_currentDate);

  void _prev() {
    setState(() {
      // FIX: wrap the result in DateUtils.dateOnly so we never accumulate
      // stray time-of-day components across repeated prev/next taps.
      _currentDate = DateUtils.dateOnly(_isMonth
          ? DateTime(_currentDate.year, _currentDate.month - 1, 1)
          : _currentDate.subtract(const Duration(days: 1)));
    });
    _loadMapData();
  }

  void _next() {
    setState(() {
      // FIX: same normalization as _prev — keep _currentDate midnight-anchored.
      _currentDate = DateUtils.dateOnly(_isMonth
          ? DateTime(_currentDate.year, _currentDate.month + 1, 1)
          : _currentDate.add(const Duration(days: 1)));
    });
    _loadMapData();
  }

  Future<void> _pickDate() async {
    final picked = await CalendarPickerHelper.show(
      context: context,
      anchorKey: _datePillKey,
      selectedDate: _currentDate,
      horizontalOffset: -60,
    );
    if (picked != null) {
      // FIX: normalize the picked date too — the picker may hand back a
      // DateTime with a non-zero time-of-day depending on its implementation.
      setState(() => _currentDate = DateUtils.dateOnly(picked));
      _loadMapData();
    }
  }

  // ── Sidebar visits filtered by selected day ───────────────────────────────
  // FIX: was comparing dt.year/month/day against _currentDate manually.
  // That's logically the same idea as DateUtils.isSameDay, but doing it by
  // hand made it easy for a stray time-of-day component (e.g. on
  // _currentDate, or on `dt` right at a UTC->local day-boundary shift from
  // `.toLocal()`) to silently break the match — which is what produced
  // "still showing previous date's data" when picking a new date. Using
  // DateUtils.isSameDay (and keeping _currentDate normalized to midnight
  // everywhere it's set — see _prev/_next/_pickDate/initState) removes that
  // whole class of mismatch.
  List<ClinicianCalendarVisitData> get _visitsForSelectedDay {
    return widget.visits.where((v) {
      if (v.visiteDateTimeFrom == null || v.visiteDateTimeFrom!.isEmpty)
        return false;
      try {
        final dt = ClinicTime.parse(v.visiteDateTimeFrom!)!;
        return DateUtils.isSameDay(dt, _currentDate);
      } catch (_) {
        return false;
      }
    }).toList();
  }

  // ── API ───────────────────────────────────────────────────────────────────
  String? _lastDay;

  void _notifyDay() {
    widget.nav?.date = _currentDate;
    final cb = widget.onRangeChanged;
    if (cb == null) return;
    final day = DateUtils.dateOnly(_currentDate);
    final key = '$day';
    if (key == _lastDay) return;
    _lastDay = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cb(day, day);
    });
  }

  String get _mapCacheKey => 'cal:map:$_selectedDateStr';

  @override
  void initState() {
    super.initState();
    if (widget.nav?.date != null) _currentDate = DateUtils.dateOnly(widget.nav!.date!);
    // _currentDate defaults to today (see field init above), so this first
    // call loads today's map data automatically. What was loaded for this day
    // before is shown at once and refreshed quietly.
    _loadMapData();
  }

  Future<void> _loadMapData() async {
    if (!mounted) return;
    final cacheKey = _mapCacheKey;
    final cached = EmrDataCache.peek<_MapSnapshot>(cacheKey);
    if (cached != null) {
      setState(() {
        _mapData = cached.data;
        _markers = cached.markers;
        _polylines = {};
        _showEmbeddedRoute = false;
        _embedLoading = false;
        _routeDestinationVisitId = null;
        _routeOrder = const [];
        _routePlan = null;
        _routeBounds = null;
        _loadingMap = false;
      });
    } else {
      setState(() {
        _loadingMap = true;
        _mapData = null;
        _markers = {};
        _polylines = {};
      });
    }
    try {
      final clinicianId = await TokenManager.getEmployeeId();

      // FIX: previously this always called getClinicianTodayMapData with no
      // date, so the MAP (markers + route) stayed pinned to "today" no matter
      // what date was selected via _prev/_next/_pickDate — even though the
      // sidebar visit list (_visitsForSelectedDay) was already filtering by
      // _currentDate correctly. Passing _currentDate here makes the map data
      // follow the selected date too, while still defaulting to today because
      // _currentDate itself is initialized to today's date.
      //
      // NOTE: this assumes getClinicianTodayMapData accepts a `selectedDate`
      // parameter as a YYYY-MM-DD string. If the underlying manager/API
      // doesn't support that yet, it needs a small update to accept and
      // forward the string to the backend endpoint (e.g. as a query param
      // like `?date=yyyy-MM-dd`).
      final data = await getClinicianTodayMapData(
        context,
        clinicianId,
        _selectedDateStr,
      );
      if (data == null || !mounted) return;

      // DEBUG — verify the clinician's real coordinates and how far each
      // visit actually is. This is the first thing to check when a visit
      // that "looks close" on screen doesn't get routed to — the map's
      // Mercator projection at low zoom can make far-apart points look
      // close, and dummy/test data sometimes has 0,0 or malformed coords.
      print('=== MapView DEBUG: _loadMapData ===');
      print('--- RAW API VALUES ---');
      print('Clinician "${data.clinician.name}" — '
          'RAW latitude=${data.clinician.latitude} (${data.clinician.latitude.runtimeType}), '
          'RAW longitude=${data.clinician.longitude} (${data.clinician.longitude.runtimeType})');
      for (final v in data.visits) {
        // Prints exactly what the API sent for THIS visit, so you can see
        // whether it actually returned real coordinates, a real address,
        // both, or neither (e.g. address present but lat/lng still 0,0 —
        // or the reverse). This tells you which field to trust per-record,
        // rather than assuming the whole dataset behaves the same way.
        print('Visit #${v.visitNumber} "${v.patientName}" (visitId: ${v.visitId}):');
        print('    RAW address  = "${v.address}"  (empty: ${v.address.trim().isEmpty})');
        print('    RAW latitude = ${v.latitude}  (zero: ${v.latitude == 0})');
        print('    RAW longitude= ${v.longitude}  (zero: ${v.longitude == 0})');
      }
      print('--- END RAW API VALUES ---');
      if (data.clinician.latitude == 0 && data.clinician.longitude == 0) {
        print('WARNING: clinician coordinates are 0,0 — this is almost certainly bad/missing data from the API.');
      }
      for (final v in data.visits) {
        final d = _distanceKm(
          data.clinician.latitude,
          data.clinician.longitude,
          v.latitude,
          v.longitude,
        );
        print('  Visit #${v.visitNumber} "${v.patientName}" (visitId: ${v.visitId}): '
            'lat=${v.latitude}, lng=${v.longitude}, address="${v.address}" — ${d.toStringAsFixed(2)} km away');
      }
      print('=== end DEBUG ===');

      final markers = await _buildMarkers(data);
      EmrDataCache.put(cacheKey, _MapSnapshot(data, markers));
      // The day may have been changed while this was loading.
      if (!mounted || cacheKey != _mapCacheKey) return;

      setState(() {
        _mapData = data;
        _markers = markers;
        _polylines = {};
        _showEmbeddedRoute = false; // back to native map + highlighted pins on every reload
        _embedLoading = false;
        _routeDestinationVisitId = null; // clear stale nearest-stop highlight on reload
        _routeOrder = const [];
        _routePlan = null;
        _routeBounds = null;
      });

      final applied = _redrawRouteAfterLoad;
      _redrawRouteAfterLoad = null;
      if (applied != null) {
        final byId = {for (final v in data.visits) v.visitId: v};
        await _drawRoute(data, [
          for (final id in applied)
            if (byId[id] != null) byId[id]!,
        ]);
        return;
      }

      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(
                data.clinician.latitude, data.clinician.longitude),
            zoom: 12,
          ),
        ),
      );
    } catch (e) {
      print('MapView _loadMapData error: $e');
    } finally {
      if (mounted && cacheKey == _mapCacheKey) setState(() => _loadingMap = false);
    }
  }

  // ── Distance helper (haversine, km) ────────────────────────────────────────
  double _degToRad(double deg) => deg * (Math.pi / 180);

  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadiusKm = 6371;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(_degToRad(lat1)) *
            Math.cos(_degToRad(lat2)) *
            Math.sin(dLng / 2) *
            Math.sin(dLng / 2);
    final c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  // ── Road route between stops ──────────────────────────────────────────────
  // NOTE: Google's Directions REST endpoint (maps.googleapis.com/.../directions)
  // does not send CORS headers, so a direct browser `http.get()` call to it
  // gets blocked on Flutter Web — that's why the route wasn't drawing at all,
  // straight or otherwise. Google's own JS Maps SDK works around this
  // internally, but a raw HTTP call from Dart can't.
  //
  // For now this uses OSRM's public routing server, which IS CORS-enabled
  // and needs no API key, so it works directly from the browser. It uses
  // the same polyline encoding Google does, so `_decodePolyline` below is
  // unchanged.
  //
  // ⚠ For production, swap this to hit your own NestJS backend (e.g. a
  // `/maps/directions` endpoint that calls Google's Directions API
  // server-side, where CORS doesn't apply) via `Api(context).get()`,
  // instead of calling a third-party public server directly.
  Future<List<LatLng>> _getRoadRoute(List<LatLng> points) async {
    if (points.length < 2) return [];
    final coords =
    points.map((p) => '${p.longitude},${p.latitude}').join(';');
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/$coords'
          '?overview=full&geometries=polyline',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['code'] == 'Ok' &&
            (body['routes'] as List).isNotEmpty) {
          final encoded = body['routes'][0]['geometry'] as String;
          return _decodePolyline(encoded);
        } else {
          print('OSRM route status: ${body['code']}');
        }
      }
    } catch (e) {
      print('Route fetch error: $e');
    }
    return [];
  }

  // ── Decode Google's encoded polyline format ───────────────────────────────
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
      // Not ~(result >> 1): on the web ~ gives an unsigned 32-bit number
      // (~0 == 4294967295), which threw every point off the map.
      lat += (result & 1) != 0 ? -(result >> 1) - 1 : result >> 1;
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? -(result >> 1) - 1 : result >> 1;
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  // Finds the single closest visit to the clinician's current location.
  // Replaces the old "sort every visit nearest-first" approach — we only
  // ever route to ONE stop (the nearest), not a multi-stop chain.
  VisitMapData _nearestVisit(ClinicianVisitsMapData data) {
    final clinicianLat = data.clinician.latitude;
    final clinicianLng = data.clinician.longitude;
    final nearest = data.visits.reduce((a, b) {
      final da = _distanceKm(clinicianLat, clinicianLng, a.latitude, a.longitude);
      final db = _distanceKm(clinicianLat, clinicianLng, b.latitude, b.longitude);
      return da <= db ? a : b;
    });
    // DEBUG — confirms which visit the haversine calculation actually picked,
    // and from which clinician coordinate it was measured. If this doesn't
    // match what "looks" nearest on screen, the map zoom/projection is
    // misleading you visually — trust this printed distance instead.
    final d = _distanceKm(clinicianLat, clinicianLng, nearest.latitude, nearest.longitude);
    print('_nearestVisit: clinician(lat=$clinicianLat, lng=$clinicianLng) -> '
        'nearest = Visit #${nearest.visitNumber} "${nearest.patientName}" '
        '(visitId: ${nearest.visitId}) at ${d.toStringAsFixed(2)} km');
    return nearest;
  }

  // FIX: was preferring the stored `address` string over lat/lng. That broke
  // routing whenever test/dummy data had a vague or malformed address (e.g.
  // "123 Main St" with no city/state, or a garbled plus-code string) —
  // Google's Directions API can't confidently resolve an ambiguous address
  // to one specific real-world point, so it silently fails to draw a route
  // (shows "More options" / a blank world map instead) rather than erroring.
  //
  // Coordinates are unambiguous, so they're now the primary source; the
  // address string is only used as a last-resort fallback if lat/lng are
  // missing/zero.
  String _routeLocationFor(VisitMapData v) {
    final hasValidCoords = v.latitude != 0 && v.longitude != 0;
    final result = hasValidCoords
        ? '${v.latitude},${v.longitude}'
        : (v.address.trim().isNotEmpty ? v.address : '${v.latitude},${v.longitude}');

    // DEBUG — shows exactly what the API gave for this visit (raw address
    // string vs raw lat/lng) and which one is actually being sent to
    // Google as the destination.
    print('_routeLocationFor: visitId=${v.visitId} "${v.patientName}" — '
        'API gave address="${v.address}", lat=${v.latitude}, lng=${v.longitude} '
        '-> using "$result" (${hasValidCoords ? "COORDINATES" : "ADDRESS fallback"})');

    return result;
  }

  // ── Fallback: open the route to the nearest visit directly in Google Maps
  // (new tab) — a guaranteed-to-work alternative to the in-app polyline,
  // since Google Maps' own web app always renders the road route correctly
  // regardless of google_maps_flutter_web's inline rendering quirks.
  Future<void> _openInGoogleMaps() async {
    if (_mapData == null || _mapData!.visits.isEmpty) return;
    final data = _mapData!;
    final nearestVisit = _nearestVisit(data);

    final origin = '${data.clinician.latitude},${data.clinician.longitude}';
    // The optimised route when there is one, else the nearest visit.
    final stops = _routeOrder.isNotEmpty ? _routeOrder : [nearestVisit];
    final destination = _routeLocationFor(stops.last);
    final waypoints =
        stops.sublist(0, stops.length - 1).map(_routeLocationFor).join('|');

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
          '&origin=${Uri.encodeComponent(origin)}'
          '&destination=${Uri.encodeComponent(destination)}'
          '${waypoints.isEmpty ? '' : '&waypoints=${Uri.encodeComponent(waypoints)}'}'
          '&travelmode=driving',
    );

    // DEBUG — this is the exact URL Google Maps will open. If the route
    // shows "More options" / a blank world map instead of a real route,
    // paste this URL directly into a browser tab to see Google's own
    // error for it — that will confirm whether origin or destination is
    // the ambiguous/bad value.
    print('_openInGoogleMaps: opening $uri');

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      print('Could not open Google Maps: $e');
    }
  }

  // ── Lock a visit's time (Optimize Routes keeps it) ──────────────────────
  bool _isLocked(int visitId, {bool calendarLocked = false}) {
    final own = _lockOverrides[visitId];
    if (own != null) return own;
    final onMap = _mapData?.visits.where((v) => v.visitId == visitId);
    if (onMap != null && onMap.isNotEmpty) return onMap.first.timeLocked;
    return calendarLocked;
  }

  Future<void> _toggleLock(int visitId, bool locked) async {
    setState(() => _lockBusy.add(visitId));
    final result = await setVisitTimeLock(context, visitId, locked);
    if (!mounted) return;
    setState(() {
      _lockBusy.remove(visitId);
      if (result.success) _lockOverrides[visitId] = locked;
    });
    EmrDataCache.remove(_mapCacheKey);
    if (!result.success) _toast(result.message);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The lock in the top-left corner of a visit box.
  Widget _lockButton(ClinicianCalendarVisitData v) {
    final id = v.visitId;
    if (id == null) return const SizedBox.shrink();
    final locked = _isLocked(id, calendarLocked: v.timeLocked);
    final done = v.isVisitCompleted == true ||
        v.isVisitMissed == true ||
        v.onWay == true;
    // The calendar API leaves canMove out for the clinician's own visits
    // (only a team visit says false): unknown means movable, as on the
    // Calendar's drag and drop (canMoveVisit).
    final canToggle = !done && v.canMove != false;
    if (!locked && !canToggle) return const SizedBox.shrink();
    final busy = _lockBusy.contains(id);
    return Tooltip(
      message: locked
          ? 'Time locked: Optimize Routes keeps this time'
              '${canToggle ? ' (click to unlock)' : ''}'
          : 'Lock this time (Optimize Routes will not move it)',
      child: InkWell(
        onTap: canToggle && !busy ? () => _toggleLock(id, !locked) : null,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: busy
              ? const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.5))
              : Icon(locked ? Icons.lock : Icons.lock_open_outlined,
                  size: 13,
                  color: locked ? EmrC.brand : Colors.grey.shade400),
        ),
      ),
    );
  }

  /// The clinic's "now" (server's clinicNow run on), not the browser's: a
  /// user in India planning a Sacramento clinician's day.
  DateTime get _clinicNow =>
      _mapData?.clinician.clinicNowAt() ?? ClinicTime.now();

  // ── Optimize Routes works for today and tomorrow only ────────────────────
  bool get _isRouteDay {
    final today = DateUtils.dateOnly(_clinicNow);
    final day = DateUtils.dateOnly(_currentDate);
    return day == today || day == DateUtils.addDaysToDate(today, 1);
  }

  bool get _isToday =>
      DateUtils.isSameDay(_currentDate, _clinicNow);

  /// "08:00" / "8:00 AM" → minutes after midnight.
  static int? _clockMinutes(String? value) {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])?\s*$')
        .firstMatch(value ?? '');
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    final ap = m.group(3)?.toUpperCase();
    if (ap == 'PM' && h < 12) h += 12;
    if (ap == 'AM' && h == 12) h = 0;
    return h * 60 + min;
  }

  static String _minutes12(int minutes) =>
      ClinicTime.time12(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

  // ── Optimize Routes: the day's visits in the best order with new times
  // (route_schedule.dart): the shortest drive from the clinician's start,
  // within their working hours, around the visits that keep their time
  // (locked, done, started or missed). The route is drawn on the map and the
  // new times are shown first; they are saved only on Apply.
  Future<void> _optimiseRoutes() async {
    if (_mapData == null || _mapData!.visits.isEmpty) return;
    if (!_isRouteDay) return;
    setState(() => _optimising = true);
    RouteSchedule? schedule;
    Map<int, VisitMapData> byId = const {};
    var noLocation = 0;
    try {
      final data = _mapData!;
      final start = LatLng(data.clinician.latitude, data.clinician.longitude);
      if (start.latitude == 0 && start.longitude == 0) {
        _toast('Your start location is missing, so the route cannot be planned.');
        return;
      }
      final candidates = <VisitMapData>[];
      final stops = <ScheduleStop>[];
      for (final v in data.visits) {
        final from = ClinicTime.parse(v.visitDateTimeFrom);
        final to = ClinicTime.parse(v.visitDateTimeTo);
        if (from == null || to == null) continue;
        if (v.latitude == 0 && v.longitude == 0) {
          noLocation++;
          continue;
        }
        candidates.add(v);
        stops.add(ScheduleStop(
          id: v.visitId,
          lat: v.latitude,
          lng: v.longitude,
          start: from,
          end: to,
          fixed: _isLocked(v.visitId) ||
              v.isVisitMissed ||
              v.visitStatus == 'VISITED' ||
              v.visitStatus == 'IN_PROGRESS',
        ));
      }
      if (candidates.isEmpty) return;
      byId = {for (final v in candidates) v.visitId: v};

      final workStart = _clockMinutes(data.clinician.workStart) ?? 8 * 60;
      final workEnd = _clockMinutes(data.clinician.workEnd) ?? 17 * 60;
      schedule = scheduleRoute(
        fromLat: start.latitude,
        fromLng: start.longitude,
        stops: stops,
        day: _currentDate,
        workStart: workStart,
        workEnd: workEnd,
        now: _clinicNow,
      );
      final order = [for (final s in schedule.visits) byId[s.id]!];
      await _drawRoute(data, order);
    } finally {
      if (mounted) setState(() => _optimising = false);
    }
    // Every early return is above, so the plan is ready here.
    if (mounted) await _showRoutePreview(schedule, byId, noLocation);
  }

  /// Draws [order] (the day's visits in the order to drive them) on the map:
  /// the road route from the clinician's start, numbered pins, the summary.
  Future<void> _drawRoute(ClinicianVisitsMapData data, List<VisitMapData> order) async {
    if (order.isEmpty) return;
    final start = LatLng(data.clinician.latitude, data.clinician.longitude);
    var km = 0.0;
    var atLat = start.latitude, atLng = start.longitude;
    for (final v in order) {
      km += haversineKm(atLat, atLng, v.latitude, v.longitude);
      atLat = v.latitude;
      atLng = v.longitude;
    }
    final plan = RoutePlan(
      order: [for (final v in order) v.visitId],
      km: km,
      optimal: true,
    );

    // Road geometry for the native map's polyline (straight lines if the
    // router is unreachable).
    final waypoints = [
      start,
      for (final v in order) LatLng(v.latitude, v.longitude),
    ];
    var routePoints = await _getRoadRoute(waypoints);
    // Straight lines between the stops when the road route is missing or
    // does not start and end where the route does.
    if (routePoints.isEmpty ||
        _distanceKm(routePoints.first.latitude, routePoints.first.longitude,
                start.latitude, start.longitude) > 5 ||
        _distanceKm(routePoints.last.latitude, routePoints.last.longitude,
                waypoints.last.latitude, waypoints.last.longitude) > 5) {
      routePoints = waypoints;
    }

    final routeMarkers = await _buildRouteMarkers(data, order);

    if (!mounted) return;
    setState(() {
      _markers = routeMarkers;
      _routeOrder = order;
      _routePlan = plan;
      _routeDestinationVisitId = order.first.visitId;
      _routeBounds = _boundsOf(waypoints);
      // Google-style route: a dark casing under a bright blue line.
      _polylines = {
        Polyline(
          polylineId: const PolylineId('optimised_route_casing'),
          points: routePoints,
          color: const Color(0xFF0B57D0),
          width: 9,
          zIndex: 1,
          geodesic: false,
        ),
        Polyline(
          polylineId: const PolylineId('optimised_route'),
          points: routePoints,
          color: EmrMapMarkers.routeBlue,
          width: 6,
          zIndex: 2,
          geodesic: false,
        ),
      };
      _routeVersion++;
      // The route is drawn on the native map itself, with every patient
      // on it (photo, stop number, name and time), not in Google's
      // embedded Directions view, which cannot show them.
      _showEmbeddedRoute = false;
      _embedLoading = false;
    });
  }

  /// The new times, old → new; Apply saves them.
  Future<void> _showRoutePreview(RouteSchedule schedule,
      Map<int, VisitMapData> byId, int noLocation) async {
    final clinician = _mapData!.clinician;
    final ws = _clockMinutes(clinician.workStart) ?? 8 * 60;
    final we = _clockMinutes(clinician.workEnd) ?? 17 * 60;
    final source = switch (clinician.workHoursSource) {
      'profile' => 'from your profile',
      'office' => 'office hours',
      _ => 'default hours',
    };
    final changes = schedule.changes;

    setState(() => _mapInteractionLocked = true);
    _activeRouteIframe?.style.pointerEvents = 'none';
    final apply = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => _RoutePreviewDialog(
        dayLabel: _dayLabel,
        hours: '${_minutes12(ws)} – ${_minutes12(we)} ($source)',
        visits: schedule.visits,
        byId: byId,
        changes: changes.length,
        afterHours: schedule.afterHours,
        noLocation: noLocation,
        lockedIds: {
          for (final s in schedule.visits)
            if (_isLocked(s.id)) s.id,
        },
      ),
    );
    if (mounted) setState(() => _mapInteractionLocked = false);
    _activeRouteIframe?.style.pointerEvents = 'auto';
    if (apply != true || !mounted || changes.isEmpty) return;

    setState(() => _optimising = true);
    final result = await applyOptimizedRoute(
      context,
      day: _selectedDateStr,
      visits: [
        for (final c in changes)
          (
            visitId: c.id,
            from: ClinicTime.toWire(c.start),
            to: ClinicTime.toWire(c.end),
          ),
      ],
    );
    if (!mounted) return;
    setState(() => _optimising = false);
    _toast(result.success
        ? 'New times saved for ${changes.length} visit${changes.length == 1 ? '' : 's'}'
        : result.message);
    if (result.success) {
      EmrDataCache.remove(_mapCacheKey);
      // The reload clears the route: draw the applied one again on the new times.
      _redrawRouteAfterLoad = [for (final v in schedule.visits) v.id];
      _loadMapData();
      widget.onRefresh?.call();
    }
  }

  static final Set<String> _registeredRouteViews = {};

  Widget? _buildEmbeddedDirections() {
    if (!_showEmbeddedRoute) return null;
    if (_mapData == null || _mapData!.visits.isEmpty) return null;
    final data = _mapData!;
    final stops = _routeOrder.isNotEmpty ? _routeOrder : [_nearestVisit(data)];

    final origin = '${data.clinician.latitude},${data.clinician.longitude}';
    final destination = _routeLocationFor(stops.last);
    // Every stop before the last, in the optimised order.
    final waypoints =
        stops.sublist(0, stops.length - 1).map(_routeLocationFor).join('|');

    final viewId = 'route_embed_$_routeVersion';

    if (!_registeredRouteViews.contains(viewId)) {
      final src = Uri(
        scheme: 'https',
        host: 'www.google.com',
        path: '/maps/embed/v1/directions',
        queryParameters: {
          'key': AppConfig.googleApiKey,
          'origin': origin,
          'destination': destination,
          if (waypoints.isNotEmpty) 'waypoints': waypoints,
          'mode': 'driving',
        },
      ).toString();

      // DEBUG — the exact embedded-directions URL loaded into the iframe.
      // Paste this into a browser tab (minus needing the iframe) to see
      // whether Google itself renders a route for these exact origin/
      // destination values, independent of anything in this Flutter code.
      print('_buildEmbeddedDirections: iframe src = $src');

      final iframe = html.IFrameElement()
        ..src = src
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
      // ✅ FIX: initialize pointer-events from the current lock state so
      // a freshly (re)registered iframe respects whatever lock state is
      // already active (e.g. rebuilt while a dialog happens to be open).
        ..style.pointerEvents = _mapInteractionLocked ? 'none' : 'auto';

      // Clear the loading overlay only once the iframe's content has
      // actually rendered — this is what removes the blank/white flash.
      iframe.onLoad.listen((_) {
        if (mounted) setState(() => _embedLoading = false);
      });

      ui_web.platformViewRegistry
          .registerViewFactory(viewId, (int _) => iframe);
      _registeredRouteViews.add(viewId);

      // ✅ FIX: keep a direct reference to this iframe DOM node so
      // _showPatientPopup() can toggle its pointer-events directly.
      // IgnorePointer (Flutter-side) does not reliably block pointer
      // events reaching this platform view — see field doc above.
      _activeRouteIframe = iframe;
    }

    return HtmlElementView(viewType: viewId);
  }

  // Builds all markers for the map. Pass `highlightVisitId` (the nearest
  // visit's visitId) to draw that one marker bigger with a gold ring, so
  // it's obvious which stop "Optimise Routes" is targeting.
  Future<Set<Marker>> _buildMarkers(
      ClinicianVisitsMapData data, {
        int? highlightVisitId,
      }) async {
    final Set<Marker> markers = {};

    // Clinician — blue pin
    markers.add(
      Marker(
        markerId: const MarkerId('clinician'),
        position: LatLng(data.clinician.latitude, data.clinician.longitude),
        infoWindow: InfoWindow(title: data.clinician.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ),
    );

    // Visits — numbered circle coloured by visitStatus
    // null lat/lng already filtered out in the manager.
    // Visits sharing the same coordinates are fanned out in a small circle
    // so they don't stack on top of each other.
    final Map<String, int> _positionCount = {};

    for (final visit in data.visits) {
      final posKey = '${visit.latitude},${visit.longitude}';
      final index = _positionCount[posKey] ?? 0;
      _positionCount[posKey] = index + 1;

      // Offset duplicate markers ~30 m apart in a spiral
      const double offsetStep = 0.00025; // ~27 m per step
      final double angle = index * (2.4); // golden-angle spacing in radians
      final double lat = visit.latitude  + (index == 0 ? 0 : offsetStep * Math.sin(angle));
      final double lng = visit.longitude + (index == 0 ? 0 : offsetStep * Math.cos(angle));

      final bool isHighlighted =
          highlightVisitId != null && visit.visitId == highlightVisitId;

      final icon = await EmrMapMarkers.visitIcon(
        photoUrl: visit.patientImageUrl,
        name: visit.patientName,
        number: visit.visitNumber,
        ring: _statusColor(visit.visitStatus),
        highlighted: isHighlighted,
      );

      markers.add(
        Marker(
          markerId: MarkerId('visit_${visit.visitId}'),
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(
            title: isHighlighted
                ? '${visit.patientName} (Nearest stop)'
                : visit.patientName,
            snippet: visit.address,
          ),
          icon: icon,
          // The same visit details page the calendar opens.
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

  /// The optimised route's markers: the clinician's start ("S") and every
  /// patient in route order (1, 2, 3 …), each with photo, name and visit
  /// time drawn next to it on the map. Tapping a patient opens the visit.
  Future<Set<Marker>> _buildRouteMarkers(
      ClinicianVisitsMapData data, List<VisitMapData> order) async {
    final clinician = data.clinician;
    final start = await EmrMapMarkers.routeStopIcon(
      photoUrl: clinician.imageUrl,
      name: clinician.name,
      detail: 'Start',
      order: 0,
      ring: EmrMapMarkers.routeBlue,
    );
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('clinician'),
        position: LatLng(clinician.latitude, clinician.longitude),
        icon: start.icon,
        anchor: start.anchor,
        zIndexInt: 3,
      ),
    };
    final seen = <String, int>{};
    for (var i = 0; i < order.length; i++) {
      final v = order[i];
      final posKey = '${v.latitude},${v.longitude}';
      final index = seen[posKey] ?? 0;
      seen[posKey] = index + 1;
      final stop = await EmrMapMarkers.routeStopIcon(
        photoUrl: v.patientImageUrl,
        name: v.patientName,
        detail: 'Visit #${v.visitNumber} · ${_fmtTime(v.visitDateTimeFrom)}',
        order: i + 1,
        ring: _statusColor(v.visitStatus),
      );
      markers.add(Marker(
        markerId: MarkerId('visit_${v.visitId}'),
        position: EmrMapMarkers.fanOut(v.latitude, v.longitude, index),
        icon: stop.icon,
        anchor: stop.anchor,
        zIndexInt: 4 + order.length - i,
        infoWindow:
            InfoWindow(title: '${i + 1}. ${v.patientName}', snippet: v.address),
        onTap: () => _openVisitDetails(v.visitId),
      ));
    }
    return markers;
  }

  LatLngBounds? _boundsOf(List<LatLng> points) {
    final ok =
        points.where((p) => p.latitude != 0 || p.longitude != 0).toList();
    if (ok.isEmpty) return null;
    var s = ok.first.latitude, n = s, w = ok.first.longitude, e = w;
    for (final p in ok) {
      s = Math.min(s, p.latitude);
      n = Math.max(n, p.latitude);
      w = Math.min(w, p.longitude);
      e = Math.max(e, p.longitude);
    }
    return LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e));
  }

  // Draws a numbered circular marker. When `isHighlighted` is true (the
  // nearest-visit destination for "Optimise Routes"), the marker is drawn
  // larger with an outer gold ring so it stands out from the rest.

  /// "Today's best route · 8 patients · 22.4 mi": the route itself, with
  /// every patient on it, is drawn on the map (see _buildRouteMarkers).
  Widget _routeSummary() {
    final plan = _routePlan!;
    return Tooltip(
      message: plan.optimal
          ? 'Best order and times for the day, within working hours; locked visits keep their time'
          : 'Near-shortest order (nearest stop + 2-opt) for a long day',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.18), blurRadius: 6),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.alt_route, size: 16, color: EmrMapMarkers.routeBlue),
          const SizedBox(width: 6),
          Text(_isToday ? "Today's best route" : "Tomorrow's best route",
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: EmrMapMarkers.routeBlue)),
          const SizedBox(width: 8),
          Text(
            '${_routeOrder.length} patient${_routeOrder.length == 1 ? '' : 's'}'
            ' · ${plan.miles.toStringAsFixed(1)} mi',
            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  // ── Card helpers ──────────────────────────────────────────────────────────
  Color _accentFor(String? type) {
    switch (type) {
      case 'SOC':    return const Color(0xFF2E7D32);
      case 'RECERT': return const Color(0xFF1565C0);
      case 'PRN':    return const Color(0xFF6A1B9A);
      default:       return Colors.grey;
    }
  }

  Color _bgFor(String? type) {
    switch (type) {
      case 'SOC':    return const Color(0xFFE8F5E9);
      case 'RECERT': return const Color(0xFFE3F2FD);
      case 'PRN':    return const Color(0xFFF3E5F5);
      default:       return Colors.grey.shade100;
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty)
      return parts[0][0].toUpperCase();
    return '?';
  }

  String _fmtTime(String? iso) {
    if (iso == null || iso.isEmpty) return '--';
    try {
      final dt = ClinicTime.parse(iso)!;
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m ${dt.hour < 12 ? 'AM' : 'PM'}';
    } catch (_) {
      return '--';
    }
  }

  // ✅ FIX: this is the actual fix for the "map zooms in/out instead of the
  // dropdown opening" bug — and now also covers the "map / embedded route
  // stays interactive underneath the Edit Details popup after Optimise
  // Routes was tapped" bug. GoogleMap / HtmlElementView are native DOM
  // platform views on Flutter Web, sitting outside Flutter's own hit-test
  // tree — a `showDialog` barrier can't block scroll/click events from
  // reaching them. So we explicitly lock the map (see _mapInteractionLocked
  // + its usage in build() below) right before the dialog opens, and
  // unlock it once the dialog is closed/popped, regardless of how it closes.
  //
  // For the native GoogleMap branch, IgnorePointer + the gesture-enabled
  // flags (zoomGesturesEnabled etc., driven by _mapInteractionLocked) are
  // enough. But once "Optimise Routes" has swapped in the embedded
  // Directions <iframe>, there are no equivalent gesture flags to disable —
  // it's a bare iframe — so IgnorePointer alone does NOT stop it from
  // eating scroll/click events on Chrome. We fix that by also setting the
  // iframe's own CSS pointer-events directly via _activeRouteIframe.
  /// A patient row opens the visit details page, as in the Week view.
  void _openVisitDetails(int visitId) {
    final nav = context.read<EMRNavigationController>();
    nav.passVisitId(id: visitId);
    nav.openVisit();
  }

  /// Edit Details (the old row action), kept reachable from the row's menu icon.
  void _showPatientPopup(BuildContext context, ClinicianCalendarVisitData v) {
    setState(() => _mapInteractionLocked = true);
    _activeRouteIframe?.style.pointerEvents = 'none';

    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => EditDetailsDialog(visit: v),
    ).then((_) {
      if (mounted) setState(() => _mapInteractionLocked = false);
      _activeRouteIframe?.style.pointerEvents = 'auto';
    });
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final dayVisits = _visitsForSelectedDay;
    _notifyDay();
    if (_showNotes.length != dayVisits.length) {
      _showNotes = List.filled(dayVisits.length, false);
    }

    final camInit = _mapData != null
        ? CameraPosition(
      target: LatLng(
          _mapData!.clinician.latitude, _mapData!.clinician.longitude),
      zoom: 12,
    )
        : _fallbackPosition;

    final embeddedDirections = _buildEmbeddedDirections();

    // FIX: only show the "Optimise Routes" button when the API actually
    // returned map data with at least one visit — with no visits there is
    // nothing to route/optimise, and tapping it would just no-op (see
    // _optimiseRoutes()'s own early-return guard above) while still taking
    // up space and looking actionable in the top bar.
    final bool _hasRoutableVisits =
        _mapData != null && _mapData!.visits.isNotEmpty;

    return LayoutBuilder(builder: (context, constraints) {
      const double minContentWidth = 1200;
      final double contentWidth = constraints.maxWidth > minContentWidth
          ? constraints.maxWidth
          : minContentWidth;
      return CustomScrollbar(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: SizedBox(
              width: contentWidth,
              height: constraints.maxHeight,
              child: Column(
                children: [
                  // ── Top bar ────────────────────────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: Padding(
                          padding: const EdgeInsets.only(left: AppSizeConst.A40, right: 20,bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(6)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  GestureDetector(
                                    onTap: _prev,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 6),
                                      child: Icon(Icons.chevron_left,
                                          size: 20, color: ColorManager.blueprime),
                                    ),
                                  ),
                                  Container(
                                      width: 1, height: 20, color: Colors.grey.shade300),
                                  InkWell(
                                    splashColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    key: _datePillKey,
                                    onTap: _pickDate,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      child: SizedBox(
                                        width: 160,
                                        child: Center(
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.calendar_month_sharp,
                                                  size: 15,
                                                  color: ColorManager.blueprime,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                    _isMonth ? _monthLabel : _dayLabel,
                                                    style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w500,
                                                        color: ColorManager.blueprime)),
                                              ]),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                      width: 1, height: 20, color: Colors.grey.shade300),
                                  InkWell(
                                    splashColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: _next,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 6),
                                      child: Icon(Icons.chevron_right,
                                          size: 20, color:ColorManager.blueprime),
                                    ),
                                  ),
                                ]),
                              ),

                              // FIX: hide the "Optimise Routes" button entirely
                              // when there's no map data yet or the API returned
                              // zero visits — nothing to optimise, so don't show
                              // an actionable-looking button that would just no-op.
                              if (_hasRoutableVisits)
                                Tooltip(
                                  message: _isRouteDay
                                      ? 'Best order and new times for the day (preview first)'
                                      : 'Optimize Routes works for today and tomorrow',
                                  child: ElevatedButton.icon(
                                  onPressed: _optimising || !_isRouteDay ? null : _optimiseRoutes,
                                  icon: _optimising
                                      ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : Image.asset('images/hh_emr/optimise.png',
                                      width: 14, height: 14),
                                  label: const Text('Optimize Routes',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ColorManager.blueprime,
                                    disabledBackgroundColor: Colors.grey.shade400,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSize.s20,),
                      const Expanded(flex: 2, child: SizedBox()),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSizeConst.A40,),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Map (left) ────────────────────────────────────────────────
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                Expanded(
                                  child: Stack(
                                    children: [
                                      // Native map with the custom highlighted/numbered
                                      // pins by default; swaps to the embedded real
                                      // route (embeddedDirections) only after
                                      // "Optimise Routes" is tapped — see
                                      // _buildEmbeddedDirections() for why.
                                      //
                                      // ✅ FIX: both branches are wrapped in
                                      // IgnorePointer(ignoring: _mapInteractionLocked)
                                      // so that while the Edit Details dialog (or any
                                      // future dialog) is open above the map, no
                                      // scroll/click event reaches the underlying DOM
                                      // platform view — that's what was causing the
                                      // map to zoom in/out instead of the dialog's
                                      // dropdown responding. NOTE: for the embedded
                                      // iframe branch this IgnorePointer is now backed
                                      // up by a direct CSS pointer-events toggle on
                                      // the iframe itself (see _activeRouteIframe /
                                      // _showPatientPopup) since IgnorePointer alone
                                      // doesn't reliably block a bare iframe platform
                                      // view.
                                      if (embeddedDirections != null)
                                        IgnorePointer(
                                          ignoring: _mapInteractionLocked,
                                          child: embeddedDirections,
                                        )
                                      else
                                        IgnorePointer(
                                          ignoring: _mapInteractionLocked,
                                          child: GoogleMap(
                                            key: ValueKey('gmap_route_$_routeVersion'),
                                            initialCameraPosition: camInit,
                                            onMapCreated: (ctrl) {
                                              _mapController = ctrl;
                                              final bounds = _routeBounds;
                                              if (bounds != null) {
                                                // Let the map lay out first.
                                                Future.delayed(
                                                    const Duration(milliseconds: 300),
                                                    () => ctrl.animateCamera(
                                                        CameraUpdate.newLatLngBounds(
                                                            bounds, 70)));
                                              } else if (_mapData != null) {
                                                ctrl.animateCamera(
                                                    CameraUpdate.newCameraPosition(
                                                        camInit));
                                              }
                                            },
                                            myLocationEnabled: false,
                                            myLocationButtonEnabled: false,
                                            zoomControlsEnabled: !_mapInteractionLocked,
                                            zoomGesturesEnabled: !_mapInteractionLocked,
                                            scrollGesturesEnabled: !_mapInteractionLocked,
                                            rotateGesturesEnabled: !_mapInteractionLocked,
                                            tiltGesturesEnabled: !_mapInteractionLocked,
                                            mapToolbarEnabled: false,
                                            markers: _markers,
                                            polylines: _polylines,
                                          ),
                                        ),
                                      if (_loadingMap || _embedLoading)
                                        Positioned.fill(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.55),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: const EmrPanelShimmer(
                                                kind: EmrSkeleton.block,
                                                padding: EdgeInsets.zero),
                                          ),
                                        ),
                                      if (_routeOrder.isNotEmpty &&
                                          _routePlan != null &&
                                          !_embedLoading)
                                        Positioned(
                                          top: 12,
                                          left: 12,
                                          child: _routeSummary(),
                                        ),
                                      if (_hasRoutableVisits)
                                        Positioned(
                                          bottom: 12,
                                          left: 12,
                                          child: InkWell(
                                            splashColor: Colors.transparent,
                                            hoverColor: Colors.transparent,
                                            highlightColor: Colors.transparent,
                                            onTap: _openInGoogleMaps,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 14, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(8),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.2),
                                                    blurRadius: 6,
                                                  )
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.open_in_new,
                                                      size: 16,
                                                      color: Colors.blue.shade600),
                                                  const SizedBox(width: 6),
                                                  Text('Open in Maps',
                                                      style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors.blue.shade600,
                                                          fontWeight: FontWeight.w600)),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 8),

                                // ── Legend ────────────────────────────────────────────
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    _legendDot(color: _colorVisited, label: 'Visited'),
                                    const SizedBox(width: 14),
                                    _legendDot(
                                        color: _colorInProgress, label: 'Visit In-Progress'),
                                    const SizedBox(width: 14),
                                    _legendDot(color: _colorNotStarted, label: 'Not Started'),
                                  ],
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSize.s20,),
                          // ── Sidebar (right) ───────────────────────────────────────────
                          Expanded(
                            flex: 2,
                            ///if any spacing issue arise horizontal add here
                            child: dayVisits.isEmpty && widget.loadingVisits
                                ? const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 5)
                                : dayVisits.isEmpty
                                ? Center(
                                child: Text('No visits today!',
                                    style: AllNoDataAvailable.customTextStyle(context)))
                                : ScrollConfiguration(
                              behavior: const ScrollBehavior().copyWith(scrollbars: false),
                              child: ListView.builder(
                                padding: const EdgeInsets.only(bottom: 8),
                                itemCount: dayVisits.length,
                                itemBuilder: (_, i) {
                                  final v = dayVisits[i];
                                  final type = v.visitTypeName ?? '';
                                  final accent = _accentFor(type);
                                  final name = v.patientName ?? '';
                                  final showNote = _showNotes[i];
                                  final timeRange =
                                      '${_fmtTime(v.visiteDateTimeFrom)}–${_fmtTime(v.visitDateTimeTo)}';

                                  return Stack(children: [
                                  InkWell(
                                    splashColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () => setState(
                                            () => _showNotes[i] = !_showNotes[i]),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(minHeight: 72),
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 6),
                                        decoration: emrRowCardDecoration(),
                                        clipBehavior: Clip.antiAlias,
                                        child: IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              // Left bar in the visit's status colour
                                              Container(width: 4, color: emrStatusLook(emrVisitStatus(
                                                  completed: v.isVisitCompleted == true,
                                                  missed: v.isVisitMissed == true,
                                                  onWay: v.onWay == true)).color),

                                              Expanded(
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.center,
                                                  children: [
                                                    // "Visit #x" — fixed width so it doesn't get squeezed
                                                    SizedBox(
                                                      width: 48,
                                                      child: Center(
                                                        child: Text(
                                                          'Visit #${i + 1}',
                                                          textAlign: TextAlign.center,
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              color: Colors.grey.shade500,
                                                              fontWeight: FontWeight.w500),
                                                        ),
                                                      ),
                                                    ),


                                                    Expanded(
                                                      child: InkWell(
                                                        splashColor: Colors.transparent,
                                                        hoverColor: Colors.transparent,
                                                        highlightColor: Colors.transparent,
                                                        onTap: () => _openVisitDetails(v.visitId ?? 0),
                                                        child: Row(
                                                          crossAxisAlignment: CrossAxisAlignment.center,
                                                          children: [
                                                            Padding(
                                                              padding: const EdgeInsets.symmetric(
                                                                  horizontal: 4, vertical: 10),
                                                              child: EmrAvatar(url: v.patientImgUrl, name: name, radius: 18, color: accent),
                                                            ),
                                                            const SizedBox(width: 8),
                                                            Expanded(
                                                              child: Column(
                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                mainAxisAlignment: MainAxisAlignment.center,
                                                                mainAxisSize: MainAxisSize.min,
                                                                children: [
                                                                  Text(
                                                                    name,
                                                                    maxLines: 1,
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: emrT(13, FontWeight.w700),
                                                                  ),
                                                                  const SizedBox(height: 2),
                                                                  Text(
                                                                    v.primaryDiagnosis ?? '',
                                                                    maxLines: 1,
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: emrT(11.5, FontWeight.w400, EmrC.ink3),
                                                                  ),
                                                                  const SizedBox(height: 3),
                                                                  // Wrap, not Row: in the narrow map side panel the
                                                                  // three chips don't fit on one line (overflowed by ~92px).
                                                                  Wrap(spacing: 5, runSpacing: 4, children: [
                                                                    if ((v.discipline ?? '').isNotEmpty) EmrChip(v.discipline!, emrDisciplineColor(v.disciplineColor), filled: true),
                                                                    if (type.isNotEmpty) EmrChip(type, accent),
                                                                    EmrChip(
                                                                        emrStatusLook(emrVisitStatus(
                                                                            completed: v.isVisitCompleted == true,
                                                                            missed: v.isVisitMissed == true,
                                                                            onWay: v.onWay == true)).label,
                                                                        emrStatusLook(emrVisitStatus(
                                                                            completed: v.isVisitCompleted == true,
                                                                            missed: v.isVisitMissed == true,
                                                                            onWay: v.onWay == true)).color),
                                                                  ]),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),

                                                    // Time/date — always shown in full, never truncated.
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 8, vertical: 10),
                                                      child: Center(
                                                        child: Text(
                                                          timeRange,
                                                          textAlign: TextAlign.right,
                                                          softWrap: false,
                                                          overflow: TextOverflow.visible,
                                                          style: emrT(12, FontWeight.w600, EmrC.brand),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              Padding(
                                                padding: const EdgeInsets.only(right: 6),
                                                child: Center(
                                                  child: Tooltip(
                                message: 'Edit details',
                                child: InkWell(
                                  onTap: () => _showPatientPopup(context, v),
                                  child: Icon(Icons.edit_outlined, size: 16, color: Colors.grey.shade500),
                                ),
                              ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    left: 6,
                                    child: _lockButton(v),
                                  ),
                                  ]);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),        // Column
            ),        // SizedBox
          ),          // Padding
        ),            // SingleChildScrollView
      );              // CustomScrollbar
    });               // LayoutBuilder
  }

  Widget _legendDot({required Color color, required String label}) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700)),
    ]);
  }
}

/// Optimize Routes preview: each visit's time now → its new time. Nothing is
/// saved until Apply.
class _RoutePreviewDialog extends StatelessWidget {
  const _RoutePreviewDialog({
    required this.dayLabel,
    required this.hours,
    required this.visits,
    required this.byId,
    required this.changes,
    required this.afterHours,
    required this.noLocation,
    required this.lockedIds,
  });

  final String dayLabel;
  final String hours;
  final List<ScheduledVisit> visits;
  final Map<int, VisitMapData> byId;
  final int changes;
  final int afterHours;
  final int noLocation;
  final Set<int> lockedIds;

  String _range(DateTime a, DateTime b) =>
      '${ClinicTime.time12(a)} – ${ClinicTime.time12(b)}';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Optimized route · $dayLabel',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.schedule, size: 15, color: Colors.black54),
              const SizedBox(width: 6),
              Text('Working hours: $hours',
                  style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
            ]),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: visits.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final s = visits[i];
                  final v = byId[s.id];
                  final locked = lockedIds.contains(s.id);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      SizedBox(
                        width: 24,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Flexible(
                                child: Text(v?.patientName ?? 'Visit ${s.id}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                              if (locked) ...[
                                const SizedBox(width: 4),
                                const Tooltip(
                                    message: 'Time locked',
                                    child: Icon(Icons.lock, size: 13)),
                              ],
                            ]),
                            if (s.fixed && !locked)
                              const Text('Keeps its time (done, started or missed)',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.black54)),
                            if (s.afterHours)
                              const Text('Ends after working hours',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.red)),
                          ],
                        ),
                      ),
                      if (s.changed) ...[
                        Text(_range(s.oldStart, s.oldEnd),
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.black45,
                                decoration: TextDecoration.lineThrough)),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(Icons.arrow_forward, size: 13),
                        ),
                      ],
                      Text(_range(s.start, s.end),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: s.afterHours
                                  ? Colors.red
                                  : s.changed
                                      ? EmrC.brand
                                      : Colors.black87)),
                    ]),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            if (noLocation > 0)
              Text(
                  '$noLocation visit${noLocation == 1 ? ' has' : 's have'} no location and '
                  'keep${noLocation == 1 ? 's' : ''} ${noLocation == 1 ? 'its' : 'their'} time.',
                  style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
            if (afterHours > 0)
              Text(
                  '$afterHours visit${afterHours == 1 ? '' : 's'} end after your working hours.',
                  style: const TextStyle(fontSize: 11.5, color: Colors.red)),
            Text(
                changes == 0
                    ? 'The visits are already in the best order; nothing to change.'
                    : 'Please let the patients know about their new times after applying.',
                style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: changes == 0 ? null : () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(backgroundColor: ColorManager.blueprime),
          child: Text(changes == 0 ? 'Apply' : 'Apply ($changes)',
              style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
