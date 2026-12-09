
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
bool alertShownOnVisit(VisitAlertKind kind, ClinicianAlertData a, int? visitId) {
  if (a.alertResolve) return false;
  return kind != VisitAlertKind.visit || a.visitId == null || a.visitId == visitId;
}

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

/// One dot per alert kind on the row; a dot goes hollow once every alert of
/// its kind was reviewed. Tapping a dot flips the card to that kind's alerts.
class VisitAlertDots extends StatelessWidget {
  final List<VisitAlertKind> kinds;

  /// Whether every alert of a kind was reviewed (hollow dot).
  final bool Function(VisitAlertKind kind) reviewed;
  final ValueChanged<VisitAlertKind>? onTap;
  const VisitAlertDots({super.key, required this.kinds, required this.reviewed, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (kinds.isEmpty) return const SizedBox(width: 8, height: 8);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final k in kinds) _dot(k, reviewed(k)),
    ]);
  }

  Widget _dot(VisitAlertKind k, bool done) => Tooltip(
        key: ValueKey('alert-dot-${k.name}'),
        message: done ? '${k.label} reviewed' : 'Show ${k.label.toLowerCase()}',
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? Colors.white : k.color,
                  border: Border.all(color: k.color, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Which alerts the clinician marked Reviewed, kept for the whole session so
/// the dashboard's polling and tab switches don't bring them back.
///
/// TODO(backend): there is no "reviewed by this clinician for this visit"
/// call. `POST /alert/:id/resolve` closes the alert for everyone (a gate code
/// must stay for the next visits), so Review is remembered here only.
class VisitAlertReviews {
  VisitAlertReviews._();
  static final Set<String> _reviewed = {};
  static final Set<String> _doneKinds = {};

  static String _key(int visitId, int alertId) => '$visitId:$alertId';
  static String _kindKey(int visitId, VisitAlertKind kind) => '$visitId:${kind.name}';
  static bool isReviewed(int visitId, int alertId) => _reviewed.contains(_key(visitId, alertId));
  static void markReviewed(int visitId, int alertId) => _reviewed.add(_key(visitId, alertId));

  /// True once every alert of this kind on the visit was reviewed (or it had
  /// none to show).
  static bool kindDone(int visitId, VisitAlertKind kind) => _doneKinds.contains(_kindKey(visitId, kind));
  static void setKindDone(int visitId, VisitAlertKind kind) => _doneKinds.add(_kindKey(visitId, kind));

  /// A new alert of [kind] was added: its dots fill again on every visit
  /// (patient and discipline alerts show on all the patient's visits) until
  /// it is reviewed. Alerts reviewed before stay reviewed.
  static void reopen(VisitAlertKind kind) => _doneKinds.removeWhere((k) => k.endsWith(':${kind.name}'));
}

/// A Today's Visits row that turns over to show its alerts.
///
/// [front] builds the normal row; it gets `flip(kind)` to call from an alert
/// dot. The back shows that kind's alerts one at a time ("Patient Alert",
/// its text, Review). Review moves to the next one not yet reviewed; after
/// the last the card turns back and that kind's dot goes hollow.
class VisitAlertFlipCard extends StatefulWidget {
  final EmrPatientVisitModel visit;
  final Widget Function(BuildContext context, ValueChanged<VisitAlertKind> flip) front;

  /// Overrides the API in tests.
  final Future<List<ClinicianAlertData>?> Function(VisitAlertKind kind)? loadAlerts;

  const VisitAlertFlipCard({
    super.key,
    required this.visit,
    required this.front,
    this.loadAlerts,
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
    // Not yet reviewed first, so Review walks through the new ones.
    shown.sort((a, b) {
      final ra = VisitAlertReviews.isReviewed(_visit.visitId, a.data.alertId) ? 1 : 0;
      final rb = VisitAlertReviews.isReviewed(_visit.visitId, b.data.alertId) ? 1 : 0;
      return ra - rb;
    });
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

  void _review() {
    if (_alerts.isEmpty) {
      if (!_failed) VisitAlertReviews.setKindDone(_visit.visitId, _kind);
      _close();
      return;
    }
    VisitAlertReviews.markReviewed(_visit.visitId, _alerts[_index].data.alertId);
    final next = _alerts.indexWhere(
      (a) => !VisitAlertReviews.isReviewed(_visit.visitId, a.data.alertId),
      _index + 1,
    );
    if (next != -1) {
      _goTo(next);
      return;
    }
    VisitAlertReviews.setKindDone(_visit.visitId, _kind);
    _close();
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
    final reviewed = alert != null && VisitAlertReviews.isReviewed(_visit.visitId, alert.data.alertId);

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
          key: ValueKey('alert-page-body-$_index'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          Text(alert.kind.label, style: emrT(14, FontWeight.w700, alert.kind.titleColor)),
          if (_alerts.length > 1) ...[
            const SizedBox(width: 8),
            Text('${_index + 1} of ${_alerts.length}', style: emrT(11, FontWeight.w500, EmrC.ink3)),
          ],
          if (reviewed) ...[
            const SizedBox(width: 8),
            Icon(Icons.check_circle, size: 14, color: EmrC.completed),
            const SizedBox(width: 3),
            Text('Reviewed', style: emrT(11, FontWeight.w500, EmrC.completed)),
          ],
        ]),
        const SizedBox(height: 8),
        if (heading.isNotEmpty && text.isNotEmpty && heading != text) ...[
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
            onPressed: _review,
            style: OutlinedButton.styleFrom(
              foregroundColor: EmrC.brand,
              side: const BorderSide(color: EmrC.brand),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              textStyle: emrT(12.5, FontWeight.w600, EmrC.brand),
            ),
            child: Text(alert == null ? 'Close' : 'Review'),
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
