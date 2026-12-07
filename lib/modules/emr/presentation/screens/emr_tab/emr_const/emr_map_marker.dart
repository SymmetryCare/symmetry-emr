import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Patient photo markers for the EMR maps, drawn like RIS Live View's
/// (`_circleIcon` in sm_live_view_screen.dart): the photo clipped to a circle
/// with a coloured ring, drawn into a bitmap for the Google Maps marker.
///
/// EMR keeps the meaning of its old numbered pins: the ring colour is the
/// visit status (Visited green, In progress orange, Not started red, as in
/// the legend) and a small badge carries the visit number, so the marker still
/// matches "Visit #n" in the side list.
class EmrMapMarkers {
  EmrMapMarkers._();

  static const Color visited = Color(0xFF43A047);
  static const Color inProgress = Color(0xFFFB8C00);
  static const Color notStarted = Color(0xFFE53935);

  /// Ring colour for a backend `visitStatus` (NOT_STARTED | IN_PROGRESS | VISITED).
  static Color statusColor(String status) {
    switch (status) {
      case 'VISITED':
        return visited;
      case 'IN_PROGRESS':
        return inProgress;
      default:
        return notStarted;
    }
  }

  // Generated icons, by what they show. Photo URLs are signed and change on
  // every API answer, so photos are keyed by their path without the query.
  static final Map<String, BitmapDescriptor> _icons = {};
  static final Map<String, Future<Uint8List?>> _photos = {};

  static String _photoKey(String url) {
    final u = Uri.tryParse(url);
    return u == null ? url : u.replace(query: '', fragment: '').toString();
  }

  /// The photo's bytes, or null when it has none or cannot be fetched (no
  /// CORS on the bucket, expired link): the marker then shows initials.
  /// Fetched through `http` (a CORS request), never drawn from an `<img>`,
  /// which a canvas could not read back on the web.
  static Future<Uint8List?> _photo(String? url) {
    if (url == null || !url.startsWith('http')) return Future.value(null);
    return _photos.putIfAbsent(_photoKey(url), () async {
      try {
        final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
        if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) return r.bodyBytes;
      } catch (_) {}
      return null;
    });
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  /// The marker for one visit. [highlighted] (the "Optimise Routes" target)
  /// is drawn larger with a gold halo.
  static Future<BitmapDescriptor> visitIcon({
    required String? photoUrl,
    required String name,
    required int number,
    required Color ring,
    bool highlighted = false,
  }) async {
    final key = '${photoUrl == null ? '' : _photoKey(photoUrl)}|$name|$number|${ring.toARGB32()}|$highlighted';
    final cached = _icons[key];
    if (cached != null) return cached;
    final bytes = await _photo(photoUrl);
    final icon = await _draw(bytes, name, number, ring, highlighted);
    // Keep an initials icon out of the cache when the photo may still load
    // later (a failed fetch is remembered per photo, so this is cheap).
    return _icons[key] = icon;
  }

  static Future<BitmapDescriptor> _draw(Uint8List? photo, String name, int number, Color ring, bool highlighted) async {
    // The photo circle is d wide; the number sits in a solid status-coloured
    // pill (about 40% of d high) on its lower-right edge, so the face stays
    // clear and the number reads at normal zoom.
    final double d = highlighted ? 64 : 52;
    final double r = d / 2;
    const double margin = 4;
    final label = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(color: Colors.white, fontSize: d * 0.30, fontWeight: FontWeight.w800, height: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final double pillH = d * 0.42;
    final double pillW = (label.width + pillH * 0.7).clamp(pillH, 200.0);
    final center = Offset(margin + r, margin + r);
    final pillCenter = Offset(center.dx + r * 0.80, center.dy + r * 0.80);
    final double w = (pillCenter.dx + pillW / 2 + margin).ceilToDouble();
    final double h = (pillCenter.dy + pillH / 2 + margin).ceilToDouble();
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      if (highlighted) {
        canvas.drawCircle(
            center,
            r + 1,
            Paint()
              ..color = const Color(0xFFFFC107)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4);
      }
      // drop shadow
      canvas.drawCircle(center.translate(0, 2), r - 1, Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5));

      final circle = Rect.fromCircle(center: center, radius: r - 2);
      canvas.save();
      canvas.clipPath(Path()..addOval(circle));
      ui.Image? image;
      if (photo != null) {
        try {
          final codec = await ui.instantiateImageCodec(photo, targetWidth: d.toInt(), targetHeight: d.toInt());
          image = (await codec.getNextFrame()).image;
        } catch (_) {
          image = null;
        }
      }
      if (image != null) {
        paintImage(canvas: canvas, rect: circle, image: image, fit: BoxFit.cover);
      } else {
        canvas.drawRect(circle, Paint()..color = Colors.white);
        canvas.drawRect(circle, Paint()..color = ring.withValues(alpha: 0.18));
        final tp = TextPainter(
          text: TextSpan(text: _initials(name), style: TextStyle(color: ring, fontSize: d * 0.34, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
      }
      canvas.restore();

      // status ring
      canvas.drawCircle(
          center,
          r - 2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..color = ring);

      // number pill: shadow, solid status colour, white outline, white bold number
      final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: pillCenter, width: pillW, height: pillH), Radius.circular(pillH / 2));
      canvas.drawRRect(pill.shift(const Offset(0, 1.5)), Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
      canvas.drawRRect(pill, Paint()..color = ring);
      canvas.drawRRect(
          pill,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5);
      label.paint(canvas, Offset(pillCenter.dx - label.width / 2, pillCenter.dy - label.height / 2));

      final img = await recorder.endRecording().toImage(w.toInt(), h.toInt());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      if (png != null) return BitmapDescriptor.bytes(png.buffer.asUint8List());
    } catch (e) {
      debugPrint('EMR marker icon failed: $e');
    }
    return BitmapDescriptor.defaultMarker;
  }

  static final Map<String, ({BitmapDescriptor icon, Offset anchor})>
      _stopIcons = {};

  /// A stop of the optimised route, drawn on the map itself: the photo with
  /// its status ring, the stop's place in the route ([order], 1 = first; 0
  /// = the clinician's start, shown as "S") in a blue badge, and a white card
  /// to its right with [name] and [detail] ("Visit #2 · 8:04 AM"). [anchor]
  /// is the photo's centre, so the photo sits exactly on the route.
  static Future<({BitmapDescriptor icon, Offset anchor})> routeStopIcon({
    required String? photoUrl,
    required String name,
    required String detail,
    required int order,
    required Color ring,
  }) async {
    final key =
        '${photoUrl == null ? '' : _photoKey(photoUrl)}|$name|$detail|$order|${ring.toARGB32()}';
    final cached = _stopIcons[key];
    if (cached != null) return cached;
    final bytes = await _photo(photoUrl);
    return _stopIcons[key] = await _drawStop(bytes, name, detail, order, ring);
  }

  static const Color routeBlue = Color(0xFF1A73E8);

  static Future<({BitmapDescriptor icon, Offset anchor})> _drawStop(
      Uint8List? photo,
      String name,
      String detail,
      int order,
      Color ring) async {
    const double d = 46, r = d / 2, margin = 8, gap = 6, padX = 9, padY = 6;
    TextPainter text(String s, double size, FontWeight weight, Color color) =>
        TextPainter(
          text: TextSpan(
              text: s,
              style: TextStyle(
                  fontSize: size,
                  fontWeight: weight,
                  color: color,
                  height: 1.15)),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 150);
    final title = text(name, 13, FontWeight.w700, const Color(0xFF1F2937));
    final sub = text(detail, 11, FontWeight.w500, const Color(0xFF6B7280));
    final cardW = math.max(title.width, sub.width) + padX * 2;
    final cardH = title.height + sub.height + padY * 2;
    const center = Offset(margin + r, margin + r);
    final cardLeft = center.dx + r + gap;
    final w = (cardLeft + cardW + margin).ceilToDouble();
    final h = (math.max(d, cardH) + margin * 2).ceilToDouble();
    final anchor = Offset(center.dx / w, center.dy / h);
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final shadow = Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

      // name card
      final card = RRect.fromRectAndRadius(
          Rect.fromLTWH(cardLeft, center.dy - cardH / 2, cardW, cardH),
          const Radius.circular(8));
      canvas.drawRRect(card.shift(const Offset(0, 1.5)), shadow);
      canvas.drawRRect(card, Paint()..color = Colors.white);
      canvas.drawRRect(
          RRect.fromRectAndCorners(
              Rect.fromLTWH(card.left, card.top, 3.5, cardH),
              topLeft: const Radius.circular(8),
              bottomLeft: const Radius.circular(8)),
          Paint()..color = ring);
      title.paint(canvas, Offset(card.left + padX, card.top + padY));
      sub.paint(
          canvas, Offset(card.left + padX, card.top + padY + title.height));

      // photo
      canvas.drawCircle(center.translate(0, 2), r - 1, shadow);
      final circle = Rect.fromCircle(center: center, radius: r - 2);
      canvas.save();
      canvas.clipPath(Path()..addOval(circle));
      ui.Image? image;
      if (photo != null) {
        try {
          final codec = await ui.instantiateImageCodec(photo,
              targetWidth: d.toInt(), targetHeight: d.toInt());
          image = (await codec.getNextFrame()).image;
        } catch (_) {}
      }
      if (image != null) {
        paintImage(
            canvas: canvas, rect: circle, image: image, fit: BoxFit.cover);
      } else {
        canvas.drawRect(circle, Paint()..color = Colors.white);
        canvas.drawRect(circle, Paint()..color = ring.withValues(alpha: 0.18));
        final tp = TextPainter(
          text: TextSpan(
              text: _initials(name),
              style: TextStyle(
                  color: ring,
                  fontSize: d * 0.34,
                  fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas,
            Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
      }
      canvas.restore();
      canvas.drawCircle(
          center,
          r - 2,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = ring);

      // route order badge (top-left of the photo)
      const double br = 10;
      final badge = Offset(center.dx - r * 0.72, center.dy - r * 0.72);
      canvas.drawCircle(badge, br + 2, Paint()..color = Colors.white);
      canvas.drawCircle(badge, br, Paint()..color = routeBlue);
      final num = TextPainter(
        text: TextSpan(
            text: order == 0 ? 'S' : '$order',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                height: 1.0)),
        textDirection: TextDirection.ltr,
      )..layout();
      num.paint(
          canvas, Offset(badge.dx - num.width / 2, badge.dy - num.height / 2));

      final img = await recorder.endRecording().toImage(w.toInt(), h.toInt());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      if (png != null)
        return (
          icon: BitmapDescriptor.bytes(png.buffer.asUint8List()),
          anchor: anchor
        );
    } catch (e) {
      debugPrint('EMR route stop icon failed: $e');
    }
    return (icon: BitmapDescriptor.defaultMarker, anchor: const Offset(0.5, 1));
  }

  /// Visits at the same address would hide each other; this fans them out in a
  /// small spiral (about 25 m a step), as RIS Live View does with its jitter.
  /// Returns the position to draw the n-th visit at [lat],[lng].
  static LatLng fanOut(double lat, double lng, int index) {
    if (index == 0) return LatLng(lat, lng);
    const step = 0.00022;
    final angle = index * 2.399963; // golden angle
    final r = step * math.sqrt(index.toDouble());
    return LatLng(lat + r * math.sin(angle), lng + r * math.cos(angle));
  }

  /// Camera move that brings every patient marker into view. Markers with no
  /// real location (0,0) and the clinician's own pin are left out. One spot
  /// (or several at one address) gets a street-level zoom instead of bounds.
  /// Null when there is no patient to show.
  /// Where the dashboard maps open (Sacramento, CA) before they move to
  /// frame the day's patients. With no patients they stay here.
  static const CameraPosition defaultCamera = CameraPosition(
    target: LatLng(38.5816, -121.4944),
    zoom: 12,
  );

  static CameraUpdate? fitPatients(Iterable<Marker> markers,
      {double padding = 48, double singleZoom = 15}) {
    return fitPoints(
        markers.where((m) => m.markerId.value != 'clinician').map((m) => m.position),
        padding: padding,
        singleZoom: singleZoom);
  }

  /// Camera move that brings every one of [all] into view (0,0 left out).
  static CameraUpdate? fitPoints(Iterable<LatLng> all,
      {double padding = 48, double singleZoom = 15}) {
    final points = all.where((p) => p.latitude != 0 || p.longitude != 0).toList();
    if (points.isEmpty) return null;
    var s = points.first.latitude, n = s;
    var w = points.first.longitude, e = w;
    for (final p in points) {
      s = math.min(s, p.latitude);
      n = math.max(n, p.latitude);
      w = math.min(w, p.longitude);
      e = math.max(e, p.longitude);
    }
    // Fanned-out visits at one address sit within ~0.001° of each other.
    if (n - s < 0.002 && e - w < 0.002) {
      return CameraUpdate.newLatLngZoom(LatLng((s + n) / 2, (w + e) / 2), singleZoom);
    }
    return CameraUpdate.newLatLngBounds(
      LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e)),
      padding,
    );
  }

  /// Applies [fitPatients] after the current frame, so the map has its size
  /// (fitting bounds on a map not yet laid out picks the wrong zoom on web).
  static void fitPatientsLater(GoogleMapController? controller,
      Iterable<Marker> markers, {double padding = 48}) {
    moveLater(controller, fitPatients(markers, padding: padding));
  }

  /// Moves the camera after the current frame (see [fitPatientsLater]).
  static void moveLater(GoogleMapController? controller, CameraUpdate? update) {
    if (controller == null || update == null) return;
    // On the web the map's element gets its real size a little after
    // onMapCreated; fitting bounds before that zooms far out.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      try {
        await controller.moveCamera(update);
      } catch (e) {
        debugPrint('EMR map fit failed: $e'); // map closed meanwhile
      }
    });
  }

  // ── New Visit Request map ───────────────────────────────────────────────────

  static final Map<String, ({BitmapDescriptor icon, Offset anchor})> _namedIcons = {};

  /// Drawn at 2x and shown at half size, so names stay sharp.
  static const double _scale = 2;

  static Future<({BitmapDescriptor icon, Offset anchor})> _render(
      Size size, Offset anchor, void Function(Canvas) paint) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_scale);
    paint(canvas);
    final img = await recorder
        .endRecording()
        .toImage((size.width * _scale).ceil(), (size.height * _scale).ceil());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    return (
      icon: png == null
          ? BitmapDescriptor.defaultMarker
          : BitmapDescriptor.bytes(png.buffer.asUint8List(), imagePixelRatio: _scale),
      anchor: Offset(anchor.dx / size.width, anchor.dy / size.height),
    );
  }

  static TextPainter _text(String s, double size, FontWeight weight, Color color) =>
      TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(fontSize: size, fontWeight: weight, color: color, height: 1.1)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 140);

  /// A patient on the New Visit Request address map: a small photo (initials
  /// when there is none) with the name under it. [requested], the patient
  /// the request is for, gets a wide red ring round both. [anchor] is the
  /// photo's centre.
  static Future<({BitmapDescriptor icon, Offset anchor})> namedPatientIcon({
    required String? photoUrl,
    required String name,
    bool requested = false,
  }) async {
    final key = '${photoUrl == null ? '' : _photoKey(photoUrl)}|$name|$requested';
    final cached = _namedIcons[key];
    if (cached != null) return cached;

    final bytes = await _photo(photoUrl);
    ui.Image? image;
    if (bytes != null) {
      try {
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64, targetHeight: 64);
        image = (await codec.getNextFrame()).image;
      } catch (_) {}
    }

    const double d = 28; // photo
    const double m = 3; // margin
    const double ringR = 44; // requested ring
    const Color ringColor = Color(0xFFB3261E);
    final label = _text(name, 9.5, FontWeight.w600, const Color(0xFF2F3A45));
    final double labelW = label.width + 8, labelH = label.height + 3;

    final double w = requested
        ? math.max(2 * ringR + 2 * m, labelW + 2 * m)
        : math.max(d, labelW) + 2 * m;
    final double h = requested ? 2 * ringR + 2 * m : m + d + 2 + labelH + m;
    // Requested: photo sits above the ring's middle, the name just below it.
    final center = requested ? Offset(w / 2, h / 2 - 8) : Offset(w / 2, m + d / 2);

    final result = await _render(Size(w, h), center, (canvas) {
      if (requested) {
        canvas.drawCircle(Offset(w / 2, h / 2), ringR - 1.5,
            Paint()..color = ringColor.withValues(alpha: 0.06));
        canvas.drawCircle(
            Offset(w / 2, h / 2),
            ringR - 1.5,
            Paint()
              ..color = ringColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5);
      }
      // photo with shadow and white border
      canvas.drawCircle(center.translate(0, 1.5), d / 2, Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
      final circle = Rect.fromCircle(center: center, radius: d / 2 - 1.5);
      canvas.save();
      canvas.clipPath(Path()..addOval(circle));
      if (image != null) {
        paintImage(canvas: canvas, rect: circle, image: image, fit: BoxFit.cover);
      } else {
        canvas.drawRect(circle, Paint()..color = const Color(0xFFE3EEF7));
        final tp = _text(_initials(name), 10, FontWeight.w700, const Color(0xFF1F6FA8));
        tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
      }
      canvas.restore();
      canvas.drawCircle(
          center,
          d / 2 - 1.5,
          Paint()
            ..color = requested ? ringColor : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);

      // name on a soft white tag
      final tag = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(center.dx, center.dy + d / 2 + 2 + labelH / 2),
              width: labelW,
              height: labelH),
          const Radius.circular(4));
      canvas.drawRRect(tag, Paint()..color = Colors.white.withValues(alpha: 0.85));
      label.paint(canvas, Offset(tag.center.dx - label.width / 2, tag.center.dy - label.height / 2));
    });
    return _namedIcons[key] = result;
  }

  static ({BitmapDescriptor icon, Offset anchor})? _homeIcon;

  /// A red pin with a white "Clinician's Home" tag to its right. [anchor] is
  /// the pin's tip.
  static Future<({BitmapDescriptor icon, Offset anchor})> clinicianHomeIcon() async {
    if (_homeIcon != null) return _homeIcon!;
    const double m = 4, pinW = 22, pinH = 30;
    final label = _text("Clinician's Home", 11, FontWeight.w700, const Color(0xFF2F3A45));
    final double tagW = label.width + 20, tagH = 24;
    final double w = m + pinW + 6 + tagW + m;
    const double h = m + pinH + m;
    const tip = Offset(m + pinW / 2, m + pinH);
    return _homeIcon = await _render(Size(w, h), tip, (canvas) {
      const c = Offset(m + pinW / 2, m + pinW / 2); // pin head centre
      final pin = Path()
        ..moveTo(tip.dx, tip.dy)
        ..quadraticBezierTo(m + 1, c.dy + 8, m, c.dy)
        ..arcToPoint(Offset(m + pinW, c.dy), radius: const Radius.circular(pinW / 2))
        ..quadraticBezierTo(m + pinW - 1, c.dy + 8, tip.dx, tip.dy)
        ..close();
      canvas.drawPath(pin.shift(const Offset(0, 1.5)), Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
      canvas.drawPath(pin, Paint()..color = const Color(0xFFE53935));
      canvas.drawCircle(c, 4, Paint()..color = const Color(0xFF8E1B18));

      final tag = RRect.fromRectAndRadius(
          Rect.fromLTWH(m + pinW + 6, c.dy - tagH / 2, tagW, tagH), const Radius.circular(12));
      canvas.drawRRect(tag.shift(const Offset(0, 1)), Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
      canvas.drawRRect(tag, Paint()..color = Colors.white);
      label.paint(canvas, Offset(tag.left + 10, tag.center.dy - label.height / 2));
    });
  }
}
