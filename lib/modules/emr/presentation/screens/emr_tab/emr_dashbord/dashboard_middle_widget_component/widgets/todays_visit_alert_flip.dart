import 'dart:math' as math;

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

/// One dot per alert kind on the row; hollow once every alert was reviewed.
/// Tapping a dot flips the card.
class VisitAlertDots extends StatelessWidget {
  final List<VisitAlertKind> kinds;
  final bool reviewed;
  final VoidCallback? onTap;
  const VisitAlertDots({super.key, required this.kinds, required this.reviewed, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (kinds.isEmpty) return const SizedBox(width: 8, height: 8);
    return Tooltip(
      message: reviewed ? 'Alerts reviewed' : 'Show alert',
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 3, children: [
              for (final k in kinds)
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reviewed ? Colors.white : k.color,
                    border: Border.all(color: k.color, width: 1.5),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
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
  static final Set<int> _doneVisits = {};

  static String _key(int visitId, int alertId) => '$visitId:$alertId';
  static bool isReviewed(int visitId, int alertId) => _reviewed.contains(_key(visitId, alertId));
  static void markReviewed(int visitId, int alertId) => _reviewed.add(_key(visitId, alertId));

  /// True once every alert of the visit was reviewed (or it had none to show).
  static bool visitDone(int visitId) => _doneVisits.contains(visitId);
  static void setVisitDone(int visitId) => _doneVisits.add(visitId);
}

/// A Today's Visits row that turns over to show its alerts.
///
/// [front] builds the normal row; it gets `flip` to call from the alert dot
/// or from a row tap. The back shows one alert at a time ("Visit Alert",
/// its text, Review). Review moves to the next alert; after the last one the
/// card turns back and the dots go hollow.
class VisitAlertFlipCard extends StatefulWidget {
  final EmrPatientVisitModel visit;
  final Widget Function(BuildContext context, VoidCallback flip) front;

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

  EmrPatientVisitModel get _visit => widget.visit;

  Future<void> _flip() async {
    setState(() {
      _flipped = true;
      _loading = true;
      _failed = false;
      _index = 0;
    });
    final kinds = visitAlertKinds(_visit.alerts);
    final results = await Future.wait(kinds.map((k) =>
        (widget.loadAlerts?.call(k) ??
            getAlertsByPatient(context: context, patientId: _visit.patientId, alertType: k.apiType))));
    if (!mounted) return;
    final shown = <_ShownAlert>[];
    var anyFailed = false;
    for (var i = 0; i < kinds.length; i++) {
      final list = results[i];
      if (list == null) {
        anyFailed = true;
        continue;
      }
      for (final a in list) {
        if (alertShownOnVisit(kinds[i], a, _visit.visitId)) shown.add(_ShownAlert(kinds[i], a));
      }
    }
    // Not yet reviewed first, so Review walks through the new ones.
    shown.sort((a, b) {
      final ra = VisitAlertReviews.isReviewed(_visit.visitId, a.data.alertId) ? 1 : 0;
      final rb = VisitAlertReviews.isReviewed(_visit.visitId, b.data.alertId) ? 1 : 0;
      return ra - rb;
    });
    setState(() {
      _alerts = shown;
      _loading = false;
      _failed = anyFailed && shown.isEmpty;
    });
  }

  void _close() => setState(() => _flipped = false);

  void _review() {
    if (_alerts.isEmpty) {
      VisitAlertReviews.setVisitDone(_visit.visitId);
      _close();
      return;
    }
    VisitAlertReviews.markReviewed(_visit.visitId, _alerts[_index].data.alertId);
    if (_index < _alerts.length - 1) {
      setState(() => _index++);
      return;
    }
    VisitAlertReviews.setVisitDone(_visit.visitId);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: _flipTransition,
      child: _flipped
          ? KeyedSubtree(key: const ValueKey('back'), child: _back())
          : KeyedSubtree(key: const ValueKey('front'), child: widget.front(context, _flip)),
    );
  }

  /// Card turn: the old face rotates 0° → 90° in the first half, the new face
  /// −90° → 0° in the second half.
  Widget _flipTransition(Widget child, Animation<double> anim) {
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (_, child) {
        // The incoming face's value runs 0 → 1, the outgoing face's 1 → 0,
        // so each face is on screen only while its value is above 0.5.
        final incoming = child!.key == ValueKey(_flipped ? 'back' : 'front');
        final t = anim.value;
        final angle = (1 - t) * math.pi; // 0 at rest, 90° at the switch
        return Visibility.maintain(
          visible: t >= 0.5,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(incoming ? -angle : angle),
            child: child,
          ),
        );
      },
    );
  }

  Widget _back() {
    final alert = _alerts.isEmpty ? null : _alerts[_index];
    final kind = alert?.kind ?? (visitAlertKinds(_visit.alerts).firstOrNull ?? VisitAlertKind.visit);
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
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
