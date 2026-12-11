import 'package:flutter/material.dart';
import 'dashboard_summary_model.dart';

const _ink = Color(0xFF686464);
const _rule = Color(0xFFE8E8E8);
/// Hover / focus wash on a row: a light, see-through grey. Not pink, so a
/// hovered row never looks like a red "needed for billing" row, and a red row
/// keeps its red under the cursor.
const _hoverFill = Color(0x0D000000); // 5% black

TextStyle _label(double size,
        {FontWeight weight = FontWeight.w400, Color color = _ink}) =>
    TextStyle(fontSize: size, height: 1.4, fontWeight: weight, color: color);

/// Background of a row that has a note to read (ProHealth design). Also the
/// red of a Late / Today's Documentation row near its billing deadline.
const kEmrNoteRowFill = Color(0xFFFCE9E9);

/// Yellow of a Late / Today's Documentation row whose billing deadline is
/// getting close (before it turns red).
const kEmrBillingSoonFill = Color(0xFFFFF6D6);

/// Row background for a billing urgency: red, yellow, or none.
Color emrBillingFill(BillingUrgency? urgency) => switch (urgency) {
      BillingUrgency.red => kEmrNoteRowFill,
      BillingUrgency.yellow => kEmrBillingSoonFill,
      null => Colors.transparent,
    };

/// A dashboard popup row that flips in place to a "Note :" card when tapped,
/// like the New Visit Request list. Tap again, or the X, to flip back.
/// Used by Late / Today's Documentation and Needs Correction.
///
/// With [noteRowsOnly], a row with a note is tinted [kEmrNoteRowFill] and
/// flips, and a row without one does nothing on tap. Its patient cell
/// ([EmrPatientLink]) and other links inside [child] keep their own taps.
class EmrNoteFlip extends StatefulWidget {
  const EmrNoteFlip({
    super.key,
    required this.note,
    required this.scale,
    required this.minHeight,
    required this.child,
    this.noteRowsOnly = false,
  });
  final String note;
  final double scale;
  final double minHeight;
  final Widget child;
  final bool noteRowsOnly;

  @override
  State<EmrNoteFlip> createState() => _EmrNoteFlipState();
}

class _EmrNoteFlipState extends State<EmrNoteFlip> {
  bool _showNote = false;

  void _toggle() => setState(() => _showNote = !_showNote);

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    final hasNote = widget.note.isNotEmpty;
    final note = Container(
      key: const ValueKey('note'),
      width: double.infinity,
      constraints: BoxConstraints(minHeight: widget.minHeight),
      padding:
          EdgeInsets.symmetric(horizontal: 17 * scale, vertical: 10 * scale),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Note :',
                    style: _label(10 * scale,
                        weight: FontWeight.w700,
                        color: const Color(0xFFBF360C))),
              ),
              Tooltip(
                message: 'Close note',
                child: InkWell(
                  onTap: _toggle,
                  customBorder: const CircleBorder(),
                  child: Icon(Icons.close,
                      size: 18 * scale, color: Colors.black45),
                ),
              ),
            ],
          ),
          SizedBox(height: 6 * scale),
          Text(
            hasNote ? widget.note : 'No Note here',
            style: _label(9 * scale, color: const Color(0xFF616161)).copyWith(
                fontStyle: hasNote ? FontStyle.normal : FontStyle.italic),
          ),
        ],
      ),
    );
    final flips = hasNote || !widget.noteRowsOnly;
    final tinted = widget.noteRowsOnly && hasNote;
    return InkWell(
      onTap: flips ? _toggle : null,
      hoverColor: _hoverFill,
      focusColor: _hoverFill,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _showNote
            ? note
            : KeyedSubtree(
                key: const ValueKey('card'),
                child: tinted
                    ? ColoredBox(color: kEmrNoteRowFill, child: widget.child)
                    : widget.child,
              ),
      ),
    );
  }
}

/// A Late / Today's Documentation row. Tapping anywhere on it, except the
/// patient ([EmrPatientLink]), opens the visit note so the clinician can
/// finish it. Its colour says how near the agency's billing deadline for the
/// visit's insurance is: yellow, then red within about a week (each agency
/// sets the days). The note is not shown as a flip card (Jackie, 12/09).
class EmrDocRow extends StatelessWidget {
  const EmrDocRow({
    super.key,
    required this.onTap,
    required this.urgency,
    required this.child,
  });
  final VoidCallback? onTap;
  final BillingUrgency? urgency;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: emrBillingFill(urgency),
        child: InkWell(
          onTap: onTap,
          hoverColor: _hoverFill,
          focusColor: _hoverFill,
          mouseCursor: onTap == null ? null : SystemMouseCursors.click,
          child: child,
        ),
      );
}

/// The patient cell of a dashboard row: its own tap target, so a tap on the
/// patient opens their chart and never flips the row ([EmrNoteFlip]).
class EmrPatientLink extends StatelessWidget {
  const EmrPatientLink({super.key, required this.onTap, required this.child});
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Tooltip(
      message: 'Open patient chart',
      waitDuration: const Duration(milliseconds: 600),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        hoverColor: Colors.black.withValues(alpha: 0.04),
        child: child,
      ),
    );
  }
}
