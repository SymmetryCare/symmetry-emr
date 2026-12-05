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
}
