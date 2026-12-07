import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visit_request_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_map_marker.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// Opened from the Address column of the New Visit Request popup: where the
/// requested patient lives, against the clinician's home, zone and (with
/// "See All Patients") the other patients they see that day. [load] fetches
/// a day's map (getVisitRequestMap: GET /patient-visits/request-map/{visitId});
/// changing the date loads again.
class VisitRequestAddressMapPopup extends StatefulWidget {
  const VisitRequestAddressMapPopup({
    super.key,
    required this.load,
    required this.date,
  });

  final Future<VisitRequestMapData> Function(DateTime date) load;
  final DateTime date;

  @override
  State<VisitRequestAddressMapPopup> createState() => _VisitRequestAddressMapPopupState();
}

class _VisitRequestAddressMapPopupState extends State<VisitRequestAddressMapPopup> {
  GoogleMapController? _controller;
  late DateTime _date = widget.date;
  bool _seeAll = false;

  VisitRequestMapData? _data;
  bool _loading = true;
  String? _error;
  int _load = 0; // ignores answers to an older date

  final Map<String, ({BitmapDescriptor icon, Offset anchor})> _patientIcons = {};
  ({BitmapDescriptor icon, Offset anchor})? _homeIcon;
  Set<Polygon> _zoneFill = const {};
  Set<Polyline> _zoneBorder = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch());
  }

  Future<void> _fetch() async {
    final load = ++_load;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.load(_date);
      final home = await EmrMapMarkers.clinicianHomeIcon();
      final icons = <String, ({BitmapDescriptor icon, Offset anchor})>{};
      for (final p in data.patients) {
        icons[p.id] = await EmrMapMarkers.namedPatientIcon(
          photoUrl: p.imageUrl,
          name: p.name,
          requested: p.isRequested,
        );
      }
      if (!mounted || load != _load) return;
      setState(() {
        _data = data;
        _homeIcon = home;
        _patientIcons
          ..clear()
          ..addAll(icons);
        _zoneFill = _zoneFillOf(data.zone);
        _zoneBorder = _zoneBorderOf(data.zone);
        // Nobody to show for this request that day: show the clinician's day.
        if (data.requested == null && data.patients.isNotEmpty) _seeAll = true;
        _loading = false;
      });
      _fit();
    } catch (e) {
      if (!mounted || load != _load) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the map. Please try again.';
      });
    }
  }

  static Set<Polygon> _zoneFillOf(List<LatLng> zone) => zone.length < 3
      ? const {}
      : {
          Polygon(
            polygonId: const PolygonId('zone'),
            points: zone,
            fillColor: const Color(0xFF2E7D32).withValues(alpha: 0.10),
            strokeWidth: 0,
            strokeColor: Colors.transparent,
            consumeTapEvents: false,
          ),
        };

  // Dotted border: Google Maps on the web ignores polyline patterns, so the
  // dashes are drawn as short lines of their own.
  static Set<Polyline> _zoneBorderOf(List<LatLng> zone) => {
        for (final (i, dash) in dashedRing(zone).indexed)
          Polyline(
            polylineId: PolylineId('zone_$i'),
            points: dash,
            color: const Color(0xFF37474F),
            width: 2,
          ),
      };

  List<VisitRequestMapPatient> get _shown {
    final patients = _data?.patients ?? const <VisitRequestMapPatient>[];
    return _seeAll ? patients : patients.where((p) => p.isRequested).toList();
  }

  Set<Marker> get _markers {
    final markers = <Marker>{};
    final home = _homeIcon;
    final homeAt = _data?.clinicianHome;
    if (home != null && homeAt != null) {
      markers.add(Marker(
        markerId: const MarkerId('home'),
        position: homeAt,
        icon: home.icon,
        anchor: home.anchor,
        zIndexInt: 1,
        infoWindow: InfoWindow(title: _data?.clinicianName ?? 'Clinician', snippet: 'Home'),
      ));
    }
    for (final p in _shown) {
      final icon = _patientIcons[p.id];
      if (icon == null) continue;
      markers.add(Marker(
        markerId: MarkerId('patient_${p.id}'),
        position: p.position,
        icon: icon.icon,
        anchor: icon.anchor,
        // The requested patient stays on top where pins overlap.
        zIndexInt: p.isRequested ? 3 : 2,
        infoWindow: InfoWindow(title: p.name, snippet: p.address),
      ));
    }
    return markers;
  }

  List<LatLng> get _framed {
    final points = [
      if (_data?.clinicianHome case final LatLng home) home,
      ..._shown.map((p) => p.position),
    ];
    // Nothing placed: frame the zone instead.
    return points.isNotEmpty ? points : (_data?.zone ?? const []);
  }

  void _fit() {
    final points = _framed;
    if (points.isEmpty) return;
    EmrMapMarkers.moveLater(
      _controller,
      EmrMapMarkers.fitPoints(
        points,
        // Room for the requested patient's ring and the chips on top.
        padding: 100,
        singleZoom: 11,
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    await _fetch();
  }

  /// What the map can't show, said over it (null when all is there).
  String? get _notice {
    final d = _data;
    if (d == null) return null;
    if (d.patients.isEmpty && d.clinicianHome == null) {
      return 'No locations could be placed for this day yet.';
    }
    if (d.requested == null && !_seeAll) {
      return "This patient's address could not be placed on the map yet.";
    }
    if (d.unplaced > 0 && _seeAll) {
      return '${d.unplaced} patient${d.unplaced == 1 ? '' : 's'} not shown: address not placed yet.';
    }
    return null;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final data = _data;
    final framed = _framed;
    final start = data?.requested?.position ?? (framed.isNotEmpty ? framed.first : null);
    final notice = _notice;
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: math.min(780, screen.width - 48),
        height: math.min(480, screen.height - 48),
        child: Stack(
          children: [
            // The map appears once there is somewhere to centre it.
            if (start != null)
              Positioned.fill(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(target: start, zoom: 8),
                  onMapCreated: (c) {
                    _controller = c;
                    _fit();
                  },
                  markers: _markers,
                  polygons: _zoneFill,
                  polylines: _zoneBorder,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  myLocationButtonEnabled: false,
                ),
              )
            else
              Positioned.fill(child: Container(color: const Color(0xFFF3F5F7))),
            if (_loading)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0x33FFFFFF),
                  child: Center(child: CircularProgressIndicator(color: EmrC.brand)),
                ),
              ),
            if (_error != null || (!_loading && notice != null))
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Center(
                  child: PointerInterceptor(
                    child: _Chip(
                      onTap: _error != null ? _fetch : () {},
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                          _error != null ? Icons.refresh_rounded : Icons.info_outline_rounded,
                          size: 16,
                          color: _error != null ? EmrC.missed : EmrC.ink2,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _error != null ? '${_error!} Tap to retry.' : notice!,
                            style: emrT(12, FontWeight.w500, _error != null ? EmrC.missed : EmrC.ink2),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            // ── Date + See All Patients ──────────────────────────────────────
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              child: Center(
                child: PointerInterceptor(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Chip(
                        onTap: _pickDate,
                        tooltip: 'Change date',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_month_outlined, size: 16, color: EmrC.brand),
                            const SizedBox(width: 10),
                            Text(usDate(_date), style: emrT(12, FontWeight.w500)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      _Chip(
                        onTap: () {
                          setState(() => _seeAll = !_seeAll);
                          _fit();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _seeAll ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                              size: 18,
                              color: EmrC.brand,
                            ),
                            const SizedBox(width: 8),
                            Text('See All Patients', style: emrT(12, FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // ── Close ────────────────────────────────────────────────────────
            Positioned(
              top: 12,
              right: 12,
              child: PointerInterceptor(
                child: _Chip(
                  tooltip: 'Close',
                  padding: const EdgeInsets.all(6),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Icon(Icons.close_rounded, size: 18, color: EmrC.ink2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White rounded pill floating over the map.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.child,
    required this.onTap,
    this.tooltip,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  });

  final Widget child;
  final VoidCallback onTap;
  final String? tooltip;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final chip = Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(padding: padding, child: child),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip!, child: chip);
  }
}

/// The closed outline of [ring] cut into dashes [dash] long with [gap]
/// between them (both in degrees), for a dotted zone border.
List<List<LatLng>> dashedRing(List<LatLng> ring, {double dash = 0.05, double gap = 0.035}) {
  if (ring.length < 2) return const [];
  final dashes = <List<LatLng>>[];
  final pts = [...ring, ring.first];
  var drawing = true; // carried across corners so the rhythm stays even
  var left = dash;
  for (var i = 0; i < pts.length - 1; i++) {
    final a = pts[i], b = pts[i + 1];
    final dLat = b.latitude - a.latitude, dLng = b.longitude - a.longitude;
    final len = math.sqrt(dLat * dLat + dLng * dLng);
    if (len == 0) continue;
    LatLng at(double t) => LatLng(a.latitude + dLat * t / len, a.longitude + dLng * t / len);
    var t = 0.0;
    while (t < len) {
      final end = math.min(len, t + left);
      if (drawing) {
        if (t == 0 && dashes.isNotEmpty && i > 0 && left < dash) {
          dashes.last.add(at(end)); // dash running round a corner
        } else {
          dashes.add([at(t), at(end)]);
        }
      }
      left -= end - t;
      t = end;
      if (left <= 1e-12) {
        drawing = !drawing;
        left = drawing ? dash : gap;
      }
    }
  }
  return dashes;
}
