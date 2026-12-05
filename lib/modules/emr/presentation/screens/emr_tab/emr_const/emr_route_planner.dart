import 'dart:math' as math;

/// One place the clinician has to visit.
class RouteStop {
  const RouteStop({required this.id, required this.lat, required this.lng});

  /// The visit id.
  final int id;
  final double lat;
  final double lng;
}

/// The order to drive the stops in, from the clinician's start.
class RoutePlan {
  const RoutePlan({
    required this.order,
    required this.km,
    required this.optimal,
    this.expanded = 0,
  });

  /// Stop ids, first to last.
  final List<int> order;

  /// Straight-line length of the whole route (start → first → … → last).
  final double km;

  /// True when A* proved the order is the shortest; false for the
  /// nearest-neighbour + 2-opt fallback used on long days.
  final bool optimal;

  /// States A* expanded (0 for the fallback).
  final int expanded;

  double get miles => km * 0.621371;

  static const empty = RoutePlan(order: [], km: 0, optimal: true);
}

/// Great-circle distance in km.
double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(a)));
}

/// Up to this many stops the order is found exactly with A*; above it
/// (2^n states) the nearest-neighbour + 2-opt fallback is used.
const kExactRouteStops = 12;

/// The shortest order to visit every stop once, starting at
/// ([fromLat], [fromLng]) and ending at the last stop (no return trip).
///
/// A* over (last stop, stops visited): g is the distance driven so far, h is
/// the cheapest hop from the last stop to any stop left plus the minimum
/// spanning tree of the stops left. Any route through the stops left uses
/// one such hop and a spanning path of them, which is never shorter than
/// their MST, so h never overestimates and the first finished route popped
/// is the shortest.
RoutePlan planRoute({
  required double fromLat,
  required double fromLng,
  required List<RouteStop> stops,
  int exactLimit = kExactRouteStops,
}) {
  if (stops.isEmpty) return RoutePlan.empty;
  final n = stops.length;
  // Node 0 is the start, node i (1..n) is stops[i - 1].
  final lat = [fromLat, for (final s in stops) s.lat];
  final lng = [fromLng, for (final s in stops) s.lng];
  final d = List.generate(
    n + 1,
    (i) => List.generate(
        n + 1, (j) => haversineKm(lat[i], lng[i], lat[j], lng[j])),
  );
  if (n > exactLimit) return _fallback(d, stops);

  final full = (1 << n) - 1;
  final mstOf = <int, double>{};
  double mst(int left) => mstOf.putIfAbsent(left, () => _mst(d, left, n));
  double h(int last, int visited) {
    final left = full & ~visited;
    if (left == 0) return 0;
    var hop = double.infinity;
    for (var i = 0; i < n; i++) {
      if (left & (1 << i) != 0) hop = math.min(hop, d[last][i + 1]);
    }
    return hop + mst(left);
  }

  int key(int last, int visited) => visited * (n + 1) + last;
  final best = <int, double>{key(0, 0): 0};
  final parent = <int, int>{};
  final open = _Heap()..push(_Node(h(0, 0), 0, 0, 0));
  var expanded = 0;
  while (open.isNotEmpty) {
    final node = open.pop();
    final k = key(node.last, node.visited);
    if (node.g > (best[k] ?? double.infinity) + 1e-12) continue; // stale
    if (node.visited == full) {
      final order = <int>[];
      for (var at = k; at != key(0, 0); at = parent[at]!) {
        order.add(stops[at % (n + 1) - 1].id);
      }
      return RoutePlan(
        order: order.reversed.toList(),
        km: node.g,
        optimal: true,
        expanded: expanded,
      );
    }
    expanded++;
    for (var i = 0; i < n; i++) {
      final bit = 1 << i;
      if (node.visited & bit != 0) continue;
      final next = node.visited | bit;
      final g = node.g + d[node.last][i + 1];
      final nk = key(i + 1, next);
      if (g < (best[nk] ?? double.infinity) - 1e-12) {
        best[nk] = g;
        parent[nk] = k;
        open.push(_Node(g + h(i + 1, next), g, i + 1, next));
      }
    }
  }
  return _fallback(d, stops); // not reached: every state reaches the goal
}

/// Prim's MST over the stops in [left] (bit i = stop node i + 1).
double _mst(List<List<double>> d, int left, int n) {
  final nodes = [
    for (var i = 0; i < n; i++)
      if (left & (1 << i) != 0) i + 1
  ];
  if (nodes.length < 2) return 0;
  final inTree = List.filled(nodes.length, false)..[0] = true;
  final cost = [for (final v in nodes) d[nodes[0]][v]];
  var total = 0.0;
  for (var added = 1; added < nodes.length; added++) {
    var pick = -1;
    for (var i = 0; i < nodes.length; i++) {
      if (!inTree[i] && (pick < 0 || cost[i] < cost[pick])) pick = i;
    }
    inTree[pick] = true;
    total += cost[pick];
    for (var i = 0; i < nodes.length; i++) {
      if (!inTree[i]) cost[i] = math.min(cost[i], d[nodes[pick]][nodes[i]]);
    }
  }
  return total;
}

/// Long days: nearest stop next, then 2-opt until no swap shortens it.
RoutePlan _fallback(List<List<double>> d, List<RouteStop> stops) {
  final n = stops.length;
  final path = <int>[]; // nodes 1..n
  final used = List.filled(n + 1, false);
  var at = 0;
  for (var step = 0; step < n; step++) {
    var next = -1;
    for (var v = 1; v <= n; v++) {
      if (!used[v] && (next < 0 || d[at][v] < d[at][next])) next = v;
    }
    used[next] = true;
    path.add(next);
    at = next;
  }
  double length(List<int> p) {
    var total = d[0][p.first];
    for (var i = 1; i < p.length; i++) {
      total += d[p[i - 1]][p[i]];
    }
    return total;
  }

  var improved = true;
  while (improved) {
    improved = false;
    for (var i = 0; i < n - 1; i++) {
      for (var j = i + 1; j < n; j++) {
        final candidate = [
          ...path.sublist(0, i),
          ...path.sublist(i, j + 1).reversed,
          ...path.sublist(j + 1),
        ];
        if (length(candidate) < length(path) - 1e-9) {
          path
            ..clear()
            ..addAll(candidate);
          improved = true;
        }
      }
    }
  }
  return RoutePlan(
    order: [for (final v in path) stops[v - 1].id],
    km: length(path),
    optimal: false,
  );
}

class _Node {
  _Node(this.f, this.g, this.last, this.visited);
  final double f;
  final double g;
  final int last;
  final int visited;
}

/// Min-heap on f (ties: larger g first, i.e. deeper, which finishes sooner).
class _Heap {
  final _items = <_Node>[];
  bool get isNotEmpty => _items.isNotEmpty;

  bool _less(_Node a, _Node b) => a.f < b.f || (a.f == b.f && a.g > b.g);

  void push(_Node node) {
    _items.add(node);
    var i = _items.length - 1;
    while (i > 0) {
      final up = (i - 1) >> 1;
      if (!_less(_items[i], _items[up])) break;
      final t = _items[i];
      _items[i] = _items[up];
      _items[up] = t;
      i = up;
    }
  }

  _Node pop() {
    final top = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _items.length && _less(_items[l], _items[m])) m = l;
        if (r < _items.length && _less(_items[r], _items[m])) m = r;
        if (m == i) break;
        final t = _items[i];
        _items[i] = _items[m];
        _items[m] = t;
        i = m;
      }
    }
    return top;
  }
}
