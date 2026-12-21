
import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/alert_manager/alert_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

/// The three kinds of visit alert, in legend order (ProHealth dashboard).
enum VisitAlertKind { patient, visit, discipline }

extension VisitAlertKindLook on VisitAlertKind {
  String get label => switch (this) {
        VisitAlertKind.patient => 'Patient Alert',
        VisitAlertKind.visit => 'Visit Alert',
        VisitAlertKind.discipline => 'Discipline Alert',
      };

  /// The `alertType` the alerts API takes.
  String get apiType => switch (this) {
        VisitAlertKind.patient => 'patient',
        VisitAlertKind.visit => 'visit',
        VisitAlertKind.discipline => 'discipline',
      };

  /// Dot / legend colour.
  Color get color => switch (this) {
        VisitAlertKind.patient => const Color(0xFFF28B82),
        VisitAlertKind.visit => const Color(0xFFE85AAD),
        VisitAlertKind.discipline => const Color(0xFF6C63D9),
      };

  /// Darker shade for the title on the flipped card.
  Color get titleColor => switch (this) {
        VisitAlertKind.patient => const Color(0xFFC2413A),
        VisitAlertKind.visit => const Color(0xFF9E1A4F),
        VisitAlertKind.discipline => const Color(0xFF4B3FB8),
      };
}

/// Whether an alert of the patient shows on this visit: open (not resolved),
/// and a visit alert only on the visit it is about (one with no visit, on
/// all). Patient and discipline alerts show on every visit.
bool alertShownOnVisit(VisitAlertKind kind, ClinicianAlertData a, int? visitId) =>
    !a.alertResolve && alertOnVisit(kind, a, visitId);

/// Whether an alert of the patient is about this visit, reviewed or not: a
/// visit alert only on the visit it is about (one with no visit, on all).
bool alertOnVisit(VisitAlertKind kind, ClinicianAlertData a, int? visitId) =>
    kind != VisitAlertKind.visit || a.visitId == null || a.visitId == visitId;

/// The alert kinds a visit row is flagged with.
List<VisitAlertKind> visitAlertKinds(VisitAlerts a) => [
      if (a.patientAlert) VisitAlertKind.patient,
      if (a.visitAlert) VisitAlertKind.visit,
      if (a.disciplineAlert) VisitAlertKind.discipline,
    ];

/// "● Patient Alert  ● Visit Alert  ● Discipline Alert" next to the
/// Today's Visits title.
class VisitAlertLegend extends StatelessWidget {
  const VisitAlertLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          for (final k in VisitAlertKind.values)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.circle, size: 9, color: k.color),
              const SizedBox(width: 5),
              Text(k.label, style: emrT(11.5, FontWeight.w500, EmrC.ink2)),
            ]),
        ],
      );
}

/// One dot per alert kind on the row. Tapping a dot flips the card to that
/// kind's alerts.
class VisitAlertDots extends StatelessWidget {
  final List<VisitAlertKind> kinds;
  final ValueChanged<VisitAlertKind>? onTap;
  const VisitAlertDots({super.key, required this.kinds, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (kinds.isEmpty) return const SizedBox(width: 8, height: 8);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final k in kinds) _dot(k),
    ]);
  }

  Widget _dot(VisitAlertKind k) => Tooltip(
        key: ValueKey('alert-dot-${k.name}'),
        message: 'Show ${k.label.toLowerCase()}',
        child: MouseRegion(
          cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null ? null : () => onTap!(k),
            // Padding gives each small dot a bigger tap area.
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(shape: BoxShape.circle, color: k.color),
              ),
            ),
          ),
        ),
      );
}

/// Alert kinds whose every alert was just resolved with Review, hidden from
/// the row until the dashboard reloads without them. Review resolves the
/// alert on the server (alerts are only active or inactive), but the visit
/// list still says "has an alert of this kind" until its next load.
///
/// A patient or discipline alert shows on every visit of the patient, so it
/// is cleared for the patient; a visit alert only for its visit.
class VisitAlertsCleared {
  VisitAlertsCleared._();

  /// Key -> when it was cleared.
  static final Map<String, DateTime> _cleared = {};

  /// Long enough for the reload after Review; after that the server decides.
  static const Duration keepFor = Duration(minutes: 2);

  static String _key(int visitId, int patientId, VisitAlertKind kind) =>
      kind == VisitAlertKind.visit ? 'v:$visitId' : 'p:$patientId:${kind.name}';

  /// Every alert of [kind] on [visitId] / [patientId] was resolved.
  static void clear(int visitId, int patientId, VisitAlertKind kind, {DateTime? now}) =>
      _cleared[_key(visitId, patientId, kind)] = now ?? DateTime.now();

  /// A new alert of [kind] was added: its dots show again.
  static void reopen(VisitAlertKind kind) => _cleared.removeWhere(
      (k, _) => kind == VisitAlertKind.visit ? k.startsWith('v:') : k.endsWith(':${kind.name}'));

  /// Forgets everything (tests).
  static void reset() => _cleared.clear();

  /// The kinds the row shows a dot for: the server's, less the ones just
  /// cleared. Once the server no longer reports a cleared kind, or [keepFor]
  /// has passed, the entry is dropped so a later alert shows again.
  static List<VisitAlertKind> shownKinds(int visitId, int patientId, VisitAlerts alerts, {DateTime? now}) {
    final at = now ?? DateTime.now();
    final server = visitAlertKinds(alerts);
    final shown = <VisitAlertKind>[];
    for (final kind in VisitAlertKind.values) {
      final key = _key(visitId, patientId, kind);
      final cleared = _cleared[key];
      if (cleared != null && (!server.contains(kind) || at.difference(cleared) > keepFor)) {
        _cleared.remove(key);
      }
      if (server.contains(kind) && !_cleared.containsKey(key)) shown.add(kind);
    }
    return shown;
  }
}

/// A Today's Visits row that turns over to show its alerts.
///
/// [front] builds the normal row; it gets `flip(kind)` to call from an alert
/// dot. The back shows that kind's alerts one at a time ("Patient Alert",
/// its text, Review). Review resolves the alert on the server and shows the
/// next one; after the last the card turns back and that kind's dot goes.
class VisitAlertFlipCard extends StatefulWidget {
  final EmrPatientVisitModel visit;
  final Widget Function(BuildContext context, ValueChanged<VisitAlertKind> flip) front;

  /// Overrides the API in tests.
  final Future<List<ClinicianAlertData>?> Function(VisitAlertKind kind)? loadAlerts;

  /// Overrides the resolve call in tests: true when the alert was resolved,
  /// else the error message to show.
  final Future<String?> Function(int alertId)? resolveAlert;

  const VisitAlertFlipCard({
    super.key,
    required this.visit,
    required this.front,
    this.loadAlerts,
    this.resolveAlert,
  });

  @override
  State<VisitAlertFlipCard> createState() => _VisitAlertFlipCardState();
}

class _ShownAlert {
  final VisitAlertKind kind;
  final ClinicianAlertData data;
  _ShownAlert(this.kind, this.data);
}

class _VisitAlertFlipCardState extends State<VisitAlertFlipCard> {
  bool _flipped = false;
  bool _loading = false;
  bool _failed = false;

  /// Review is waiting for the server.
  bool _resolving = false;
  List<_ShownAlert> _alerts = const [];
  int _index = 0;

  /// +1 when the shown alert moved forward, -1 back: which way it slides.
  int _direction = 1;

  /// Horizontal distance dragged so far in the current swipe.
  double _dragDx = 0;
  VisitAlertKind _kind = VisitAlertKind.patient;

  /// Bumped per flip, so a slow load of an earlier dot can't overwrite the
  /// alerts of the dot tapped after it.
  int _load = 0;

  EmrPatientVisitModel get _visit => widget.visit;

  Future<void> _flip(VisitAlertKind kind) async {
    final load = ++_load;
    setState(() {
      _flipped = true;
      _loading = true;
      _failed = false;
      _index = 0;
      _direction = 1;
      _kind = kind;
      _alerts = const [];
    });
    final list = await (widget.loadAlerts?.call(kind) ??
        getAlertsByPatient(context: context, patientId: _visit.patientId, alertType: kind.apiType));
    if (!mounted || load != _load) return;
    final shown = [
      for (final a in list ?? const <ClinicianAlertData>[])
        if (alertShownOnVisit(kind, a, _visit.visitId)) _ShownAlert(kind, a),
    ];
    setState(() {
      _alerts = shown;
      _loading = false;
      _failed = list == null;
    });
  }

  void _close() => setState(() => _flipped = false);

  /// Shows alert [i], sliding in from the side it lies on (page indicator
  /// tap, or Review moving to the next one).
  void _goTo(int i) {
    if (i == _index || i < 0 || i >= _alerts.length) return;
    setState(() {
      _direction = i > _index ? 1 : -1;
      _index = i;
    });
  }

  /// Swipe left = next alert, right = previous. A short fast flick or a
  /// longer slow drag both count.
  void _onSwipeEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final dx = _dragDx;
    _dragDx = 0;
    if (v < -250 || dx < -40) {
      _goTo(_index + 1);
    } else if (v > 250 || dx > 40) {
      _goTo(_index - 1);
    }
  }

  /// The kind has nothing left to show on this visit: its dot goes.
  void _clearKind() => VisitAlertsCleared.clear(_visit.visitId, _visit.patientId, _kind);

  Future<String?> _resolve(int alertId) async {
    final result = await resolveAlert(context: context, alertId: alertId);
    return result.success ? null : result.message;
  }

  /// Review: resolves the alert shown (it becomes inactive for everyone),
  /// takes it off the card and shows the next; after the last, turns back.
  Future<void> _review() async {
    if (_resolving) return;
    if (_alerts.isEmpty) {
      if (!_failed) _clearKind();
      _close();
      return;
    }
    final shown = _alerts[_index];
    final load = _load;
    setState(() => _resolving = true);
    final error = await (widget.resolveAlert?.call(shown.data.alertId) ?? _resolve(shown.data.alertId));
    if (!mounted) return;
    setState(() => _resolving = false);
    // Another dot was tapped meanwhile: that kind's list is on the card now.
    if (load != _load) return;
    if (error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(error.trim().isEmpty ? "Couldn't review this alert. Please try again." : error)),
      );
      return;
    }
    final left = [for (final a in _alerts) if (a.data.alertId != shown.data.alertId) a];
    if (left.isEmpty) {
      _clearKind();
      setState(() => _alerts = const []);
      _close();
      return;
    }
    setState(() {
      _alerts = left;
      _direction = 1;
      if (_index >= left.length) _index = left.length - 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Swaps faces instantly: the Y-axis card-turn animation was removed on
    // request (2026-12-07).
    return _flipped
        ? KeyedSubtree(key: const ValueKey('back'), child: _back())
        : KeyedSubtree(key: const ValueKey('front'), child: widget.front(context, _flip));
  }

  Widget _back() {
    final alert = _alerts.isEmpty ? null : _alerts[_index];
    final kind = _kind;

    Widget body;
    if (_loading) {
      body = const EmrShimmer(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          EmrShimmerBox(width: 110, height: 13),
          SizedBox(height: 10),
          EmrShimmerBox(width: 220, height: 11),
        ]),
      );
    } else if (alert == null) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(kind.label, style: emrT(14, FontWeight.w700, kind.titleColor)),
        const SizedBox(height: 8),
        Text(
          _failed ? "Couldn't load this alert. Please try again." : 'No details found for this alert.',
          style: emrT(12.5, FontWeight.w400, EmrC.ink2),
        ),
      ]);
    } else {
      final heading = alert.data.alertHeading.trim();
      final text = alert.data.alertBody.trim();
      final page = Column(
          key: ValueKey('alert-page-body-${alert.data.alertId}'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          Text(alert.kind.label, style: emrT(14, FontWeight.w700, alert.kind.titleColor)),
          if (_alerts.length > 1) ...[
            const SizedBox(width: 8),
            Text('${_index + 1} of ${_alerts.length}', style: emrT(11, FontWeight.w500, EmrC.ink3)),
          ],
        ]),
        const SizedBox(height: 8),
        if (alert.data.headingToShow != null) ...[
          Text(heading, style: emrT(12.5, FontWeight.w600, EmrC.ink)),
          const SizedBox(height: 2),
        ],
        Text(
          text.isNotEmpty ? text : heading,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: emrT(12.5, FontWeight.w400, EmrC.ink2),
        ),
      ]);
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Slides sideways between alerts, like scrolling a carousel; swipe
        // (touch or mouse drag) to move between them.
        GestureDetector(
          key: const ValueKey('alert-swipe'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _alerts.length > 1 ? (_) => _dragDx = 0 : null,
          onHorizontalDragUpdate: _alerts.length > 1 ? (d) => _dragDx += d.primaryDelta ?? 0 : null,
          onHorizontalDragEnd: _alerts.length > 1 ? _onSwipeEnd : null,
          child: ClipRect(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, if (current != null) current],
            ),
            transitionBuilder: (child, anim) {
              final incoming = child.key == page.key;
              final from = incoming ? _direction.toDouble() : -_direction.toDouble();
              return SlideTransition(
                position: Tween(begin: Offset(from, 0), end: Offset.zero).animate(anim),
                child: child,
              );
            },
            child: page,
          ),
        ),
        ),
        if (_alerts.length > 1) ...[
          const SizedBox(height: 8),
          AlertPageIndicator(
            count: _alerts.length,
            index: _index,
            color: alert.kind.titleColor,
            onTap: _goTo,
          ),
        ],
      ]);
    }

    return Container(
      margin: const EdgeInsets.only(top: 6),
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: emrRowCardDecoration(),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(child: body),
        const SizedBox(width: 12),
        if (!_loading)
          OutlinedButton(
            onPressed: _resolving ? null : _review,
            style: OutlinedButton.styleFrom(
              foregroundColor: EmrC.brand,
              side: const BorderSide(color: EmrC.brand),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              textStyle: emrT(12.5, FontWeight.w600, EmrC.brand),
            ),
            child: _resolving
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(alert == null ? 'Close' : 'Review'),
          ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Back to visit',
          onPressed: _close,
          icon: const Icon(Icons.close, size: 16),
          color: EmrC.ink3,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        ),
      ]),
    );
  }
}

/// Dots under the alert when a kind has more than one: the current alert's
/// dot is a wider pill; tapping a dot slides to that alert.
class AlertPageIndicator extends StatelessWidget {
  final int count;
  final int index;
  final Color color;
  final ValueChanged<int> onTap;
  const AlertPageIndicator({
    super.key,
    required this.count,
    required this.index,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < count; i++)
          Tooltip(
            key: ValueKey('alert-page-$i'),
            message: 'Alert ${i + 1} of $count',
            child: MouseRegion(
              cursor: i == index ? MouseCursor.defer : SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                // Padding gives each small dot a bigger tap area.
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    width: i == index ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == index ? color : color.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]);
}
