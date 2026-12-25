import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/case_confidence_data.dart';

const Color _recertColor = Color(0xFF2E7D32);
const Color _dischargeColor = Color(0xFFC62828);
const double _cardWidth = 320;
const double _cardMaxHeight = 400;

/// The Decision column of the Recert/DC tab: "Recert" or "Discharge" with the
/// disciplines that chose it. Each discipline's reason opens in a card on
/// hover, and stays open on click or tap (tablets have no hover).
class RecertDecisionCell extends StatefulWidget {
  final RecertDecisionsData? decisions;

  /// The row's plain decision, for a server that sends no [decisions].
  final String? decision;

  const RecertDecisionCell({super.key, this.decisions, this.decision});

  @override
  State<RecertDecisionCell> createState() => _RecertDecisionCellState();
}

class _RecertDecisionCellState extends State<RecertDecisionCell> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  Timer? _hideTimer;
  bool _pinned = false;
  bool _above = false;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _show() {
    _hideTimer?.cancel();
    if (_portal.isShowing) return;
    // Open upwards when the row is near the bottom of the screen.
    final box = context.findRenderObject() as RenderBox;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final screen = MediaQuery.sizeOf(context).height;
    setState(() => _above =
        screen - bottom < _cardMaxHeight && bottom > screen - bottom);
    _portal.show();
  }

  void _hide() {
    _hideTimer?.cancel();
    _pinned = false;
    if (_portal.isShowing) _portal.hide();
  }

  // A short wait, so the pointer can move from the cell onto the card.
  void _hideSoon() {
    if (_pinned) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted && !_pinned) _hide();
    });
  }

  void _toggle() {
    if (_pinned) {
      _hide();
    } else {
      _pinned = true;
      _show();
    }
  }

  @override
  Widget build(BuildContext context) {
    final decisions = widget.decisions;
    if (decisions == null) {
      final plain = widget.decision?.trim() ?? '';
      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: plain.isEmpty
            ? Text('Not decided',
                style: TextStyle(fontSize: 12, color: ColorManager.mediumgrey))
            : _DecisionLine(
                label: plain,
                recert: !plain.toLowerCase().startsWith('discharge')),
      );
    }

    final recert = decisions.names(recert: true);
    final discharge = decisions.names(recert: false);
    return Align(
      alignment: Alignment.centerLeft,
      child: TapRegion(
        groupId: this,
        onTapOutside: (_) => _hide(),
        child: CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _portal,
            overlayChildBuilder: _buildCard,
            child: MouseRegion(
              onEnter: (_) => _show(),
              onExit: (_) => _hideSoon(),
              child: Semantics(
                button: true,
                label: 'Show the reason',
                child: InkWell(
                  onTap: _toggle,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (recert.isNotEmpty)
                          _DecisionLine(
                              label: 'Recert',
                              disciplines: recert,
                              recert: true),
                        if (discharge.isNotEmpty)
                          _DecisionLine(
                              label: 'Discharge',
                              disciplines: discharge,
                              recert: false),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final decisions = widget.decisions;
    if (decisions == null) return const SizedBox.shrink();
    return Positioned(
      width: math.min(_cardWidth, MediaQuery.sizeOf(context).width - 16),
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: _above ? Alignment.topLeft : Alignment.bottomLeft,
        followerAnchor: _above ? Alignment.bottomLeft : Alignment.topLeft,
        child: TapRegion(
          groupId: this,
          child: MouseRegion(
            onEnter: (_) => _hideTimer?.cancel(),
            onExit: (_) => _hideSoon(),
            child: _ReasonCard(decisions: decisions),
          ),
        ),
      ),
    );
  }
}

class _DecisionLine extends StatelessWidget {
  final String label;
  final String disciplines;
  final bool recert;

  const _DecisionLine(
      {required this.label, this.disciplines = '', required this.recert});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: recert ? _recertColor : _dischargeColor,
        ),
        children: [
          if (disciplines.isNotEmpty)
            TextSpan(
              text: '  $disciplines',
              style: TextStyle(
                  fontWeight: FontWeight.w400, color: ColorManager.mediumgrey),
            ),
        ],
      ),
    );
  }
}

class _ReasonCard extends StatelessWidget {
  final RecertDecisionsData decisions;
  const _ReasonCard({required this.decisions});

  @override
  Widget build(BuildContext context) {
    final grey = TextStyle(fontSize: 11, color: ColorManager.mediumgrey);
    final episode =
        decisions.episodeNo > 0 ? ' - Episode ${decisions.episodeNo}' : '';
    final oasisDate = _usDate(decisions.oasisDate);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.white,
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: _cardMaxHeight - 8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Recert/DC Decision$episode',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ColorManager.darkgrey)),
                for (final d in decisions.disciplines) ...[
                  const Divider(height: 18),
                  _DecisionLine(
                    label: d.isRecert ? 'Recert' : 'Discharge',
                    disciplines: d.discipline,
                    recert: d.isRecert,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.reason.isEmpty ? 'No reason given' : d.reason,
                    style:
                        TextStyle(fontSize: 12, color: ColorManager.darkgrey),
                  ),
                  if (_usDate(d.dischargeDate).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Discharge date: ${_usDate(d.dischargeDate)}',
                        style: grey),
                  ],
                  if (_decidedBy(d).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(_decidedBy(d), style: grey),
                  ],
                ],
                if (decisions.oasisDiscipline.isNotEmpty) ...[
                  const Divider(height: 18),
                  Text(
                    oasisDate.isEmpty
                        ? 'Recert OASIS: ${decisions.oasisDiscipline}, no visit yet'
                        : 'Recert OASIS: ${decisions.oasisDiscipline} visit on $oasisDate',
                    style: grey,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _decidedBy(DisciplineDecisionData d) => [
        if (d.decidedByName.isNotEmpty) d.decidedByName,
        if (_usDate(_localDay(d.decidedAt)).isNotEmpty)
          _usDate(_localDay(d.decidedAt)),
      ].join(', ');

  /// `decidedAt` is a moment in time, not a calendar date, so it is shown in
  /// the browser's time zone.
  static String _localDay(String iso) =>
      DateTime.tryParse(iso)?.toLocal().toIso8601String() ?? '';

  /// "2027-02-12T..." -> "02/12/2027". The day as sent, never shifted to the
  /// browser's time zone; empty when it is not a date.
  static String _usDate(String iso) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso);
    return m == null ? '' : '${m[2]}/${m[3]}/${m[1]}';
  }
}
