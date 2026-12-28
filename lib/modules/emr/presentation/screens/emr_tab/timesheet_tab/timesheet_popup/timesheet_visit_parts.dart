import 'package:flutter/material.dart';

import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_code.dart';

/// The code a Timesheet row shows for its visit type: the same code as the
/// strip on the dashboard's Today's Visits (SOC, ROC, EVAL, RECERT, REEVAL, DC, PRN, SUPERVISORY, REVISIT).
String timesheetVisitWord(String? typeOfVisit) => todayVisitStripCode(typeOfVisit);

/// The coloured strip on the left of a Timesheet row, drawn exactly like the
/// strip on Today's Visits: same code, colours and lettering, the full visit
/// type name in the tooltip.
class TimesheetVisitTypeStrip extends StatelessWidget {
  final String? typeOfVisit;
  final double height;

  const TimesheetVisitTypeStrip({super.key, required this.typeOfVisit, this.height = 64});

  @override
  Widget build(BuildContext context) {
    final code = timesheetVisitWord(typeOfVisit);
    final colors = visitTypeColors(code);
    return Tooltip(
      message: typeOfVisit ?? '',
      child: Container(
        width: 18,
        height: height,
        padding: const EdgeInsets.all(2),
        color: colors.strip,
        alignment: Alignment.center,
        child: RotatedBox(
          quarterTurns: 3,
          // A long word (SUPERVISORY) shrinks to fit a short strip instead of being cut.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              code,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: colors.text,
                letterSpacing: 0.6,
              ),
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

/// Makes a Timesheet visit row tappable as a whole: a tap anywhere on it
/// calls [onOpenVisit] with [visitId] (Visit Details). Without a callback or
/// a visit id the row is shown as is.
class TimesheetVisitTapTarget extends StatelessWidget {
  final int visitId;
  final ValueChanged<int>? onOpenVisit;
  final Widget child;

  const TimesheetVisitTapTarget({
    super.key,
    required this.visitId,
    required this.onOpenVisit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final open = onOpenVisit;
    if (open == null || visitId <= 0) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => open(visitId),
        mouseCursor: SystemMouseCursors.click,
        child: child,
      ),
    );
  }
}

/// The calendar icon before a visit's date in the Timesheet day popup rows
/// (assets/svg/timesheet_date_icon.svg, in its own #008ABD).
class TimesheetDateIcon extends StatelessWidget {
  final double height;

  const TimesheetDateIcon({super.key, this.height = 12});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        'assets/svg/timesheet_date_icon.svg',
        // The SVG is 15 x 17.
        width: height * 15 / 17,
        height: height,
        excludeFromSemantics: true,
      );
}

/// What a payroll row shows: the drive's pay, the visit's pay and the card
/// colour (as in the Timesheet design: green done, pink still pending). A
/// missed visit pays neither the drive nor the visit.
class PayrollRowPay {
  final bool missed;
  final String driving;
  final String visit;
  final Color drivingColor;
  final Color visitColor;
  final Color cardColor;

  const PayrollRowPay({
    required this.missed,
    required this.driving,
    required this.visit,
    required this.drivingColor,
    required this.visitColor,
    required this.cardColor,
  });
}

const _payGreen = Color(0xFF1E7B3A);
const _payRed = Color(0xFFC62828);

PayrollRowPay payrollRowPay(VisitRangeItemData item) {
  String money(double? v) => '\$${(v ?? 0).toStringAsFixed(2)}';
  final missed = item.isVisitMissed == true;
  final done = item.isVisitCompleted == true;
  if (missed) {
    return const PayrollRowPay(
      missed: true,
      driving: '\$0.00',
      visit: '\$0.00',
      drivingColor: _payRed,
      visitColor: _payRed,
      cardColor: Color(0xFFF1F8EE),
    );
  }
  return PayrollRowPay(
    missed: false,
    driving: money(item.drivingCost),
    visit: money(item.visitCharge),
    drivingColor: _payGreen,
    visitColor: done ? _payGreen : _payRed,
    cardColor: done ? const Color(0xFFF1F8EE) : const Color(0xFFFDECEC),
  );
}
