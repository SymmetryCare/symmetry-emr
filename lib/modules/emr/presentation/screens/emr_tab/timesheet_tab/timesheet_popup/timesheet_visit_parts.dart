import 'package:flutter/material.dart';

import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_code.dart';

/// The one word a Timesheet row shows for its visit type, instead of an
/// acronym of the full name ("Skilled Nursing Visit Note" → Revisit,
/// "OASIS RN Recert" → Recert). Uses the same codes as Today's Visits.
String timesheetVisitWord(String? typeOfVisit) => switch (visitTypeCode(typeOfVisit)) {
      'SOC' => 'SOC',
      'ROC' => 'ROC',
      'RECERT' => 'Recert',
      'DC' => 'Discharge',
      'REEVAL' => 'Re-eval',
      'EVAL' => 'Eval',
      'SUP' => 'Supervisory',
      'PRN' => 'PRN',
      'MISSED' => 'Missed',
      'REVISIT' => 'Revisit',
      _ => 'Visit',
    };

/// The coloured strip on the left of a Timesheet row: the visit type's
/// colour (as on Today's Visits) with its one word, dark on the pastel strip.
class TimesheetVisitTypeStrip extends StatelessWidget {
  final String? typeOfVisit;
  final double height;

  const TimesheetVisitTypeStrip({super.key, required this.typeOfVisit, this.height = 64});

  @override
  Widget build(BuildContext context) {
    final colors = visitTypeColors(visitTypeCode(typeOfVisit));
    return Tooltip(
      message: typeOfVisit ?? '',
      child: Container(
        width: 22,
        height: height,
        decoration: BoxDecoration(
          color: colors.strip,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            timesheetVisitWord(typeOfVisit),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: colors.text,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// The colours of a row's status chip.
({Color bg, Color fg}) timesheetStatusColors(String status) => switch (status) {
      'Completed' => (bg: const Color(0xFFE3F5E8), fg: const Color(0xFF1E7B3A)),
      'Note submitted' => (bg: const Color(0xFFE3EEFB), fg: const Color(0xFF1F4E87)),
      'Needs correction' => (bg: const Color(0xFFFDE7E4), fg: const Color(0xFFB3261E)),
      'Missed' => (bg: const Color(0xFFF3D3D3), fg: const Color(0xFF8C1D1D)),
      _ => (bg: const Color(0xFFFFF1DC), fg: const Color(0xFF9A5B00)),
    };

/// A row's status and whether it is paid, as two small chips.
class TimesheetStatusChips extends StatelessWidget {
  final String status;
  final bool paid;

  const TimesheetStatusChips({super.key, required this.status, required this.paid});

  @override
  Widget build(BuildContext context) {
    final s = timesheetStatusColors(status);
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      children: [
        _Chip(text: status, bg: s.bg, fg: s.fg),
        paid
            ? const _Chip(text: 'Paid', bg: Color(0xFFE3F5E8), fg: Color(0xFF1E7B3A), icon: Icons.check_circle)
            : const _Chip(text: 'Unpaid', bg: Color(0xFFF1F1F1), fg: Color(0xFF5F5F5F), icon: Icons.schedule),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;

  const _Chip({required this.text, required this.bg, required this.fg, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 3),
          ],
          Text(text, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}

/// The scrolling list of a day's visits in the Timesheet popups, with a
/// visible scrollbar so every row can be reached.
class TimesheetVisitListView extends StatefulWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final double height;

  const TimesheetVisitListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 360,
  });

  @override
  State<TimesheetVisitListView> createState() => _TimesheetVisitListViewState();
}

class _TimesheetVisitListViewState extends State<TimesheetVisitListView> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: ListView.builder(
          controller: _controller,
          padding: const EdgeInsets.only(right: 10, bottom: 8),
          itemCount: widget.itemCount,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: widget.itemBuilder(context, i),
          ),
        ),
      ),
    );
  }
}
