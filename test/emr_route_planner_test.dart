import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_route_planner.dart';

/// Shortest order by trying every permutation (the reference for A*).
double _bruteForce(double lat, double lng, List<RouteStop> stops) {
  var best = double.infinity;
  void go(double atLat, double atLng, List<RouteStop> left, double sum) {
    if (sum >= best) return;
    if (left.isEmpty) {
      best = sum;
      return;
    }
    for (final s in left) {
      go(s.lat, s.lng, [...left]..remove(s),
          sum + haversineKm(atLat, atLng, s.lat, s.lng));
    }
  }

  go(lat, lng, stops, 0);
  return best;
}

double _length(double lat, double lng, List<RouteStop> stops, List<int> order) {
  final byId = {for (final s in stops) s.id: s};
  var total = 0.0;
  var atLat = lat, atLng = lng;
  for (final id in order) {
    final s = byId[id]!;
    total += haversineKm(atLat, atLng, s.lat, s.lng);
    atLat = s.lat;
    atLng = s.lng;
  }
  return total;
}

void main() {
  test('no stops: empty plan', () {
    expect(planRoute(fromLat: 38.6, fromLng: -121.4, stops: const []).order,
        isEmpty);
  });

  test('stops on a line are driven outward in order', () {
    final stops = [
      for (final (id, east) in [(3, .03), (1, .01), (4, .04), (2, .02)])
        RouteStop(id: id, lat: 38.6, lng: -121.4 + east),
    ];
    final plan = planRoute(fromLat: 38.6, fromLng: -121.4, stops: stops);
    expect(plan.order, [1, 2, 3, 4]);
    expect(plan.optimal, isTrue);
  });

  test('A* matches brute force on random days of 1 to 8 stops', () {
    final r = math.Random(7);
    for (var round = 0; round < 40; round++) {
      final count = 1 + r.nextInt(8);
      final stops = [
        for (var i = 0; i < count; i++)
          RouteStop(
            id: 100 + i,
            lat: 38.5 + r.nextDouble() * .2,
            lng: -121.5 + r.nextDouble() * .2,
          ),
      ];
      final plan = planRoute(fromLat: 38.6, fromLng: -121.4, stops: stops);
      expect(plan.order.toSet(), stops.map((s) => s.id).toSet());
      expect(plan.km, closeTo(_bruteForce(38.6, -121.4, stops), 1e-9));
      expect(plan.km, closeTo(_length(38.6, -121.4, stops, plan.order), 1e-9));
    }
  });

  test('long days use the 2-opt fallback and still visit every stop', () {
    final r = math.Random(3);
    final stops = [
      for (var i = 0; i < 20; i++)
        RouteStop(
            id: i,
            lat: 38.5 + r.nextDouble() * .2,
            lng: -121.5 + r.nextDouble() * .2),
    ];
    final plan = planRoute(fromLat: 38.6, fromLng: -121.4, stops: stops);
    expect(plan.optimal, isFalse);
    expect(plan.order.toSet().length, 20);
    expect(plan.km, closeTo(_length(38.6, -121.4, stops, plan.order), 1e-9));
  });
}
