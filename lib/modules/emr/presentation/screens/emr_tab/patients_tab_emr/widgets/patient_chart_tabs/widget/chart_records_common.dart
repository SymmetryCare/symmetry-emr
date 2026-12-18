import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// Shown when a chart section could not be loaded and there is nothing
/// cached to show instead.
class ChartErrorState extends StatelessWidget {
  const ChartErrorState({super.key, required this.what, required this.onRetry});
  final String what;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 34, color: EmrC.missed),
            const SizedBox(height: 8),
            Text('Could not load $what', style: emrT(13, FontWeight.w500, EmrC.ink2)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ]),
        ),
      );
}

/// A pill filter with a count ("Active 4"), used above the chart tables.
class ChartCountPill extends StatelessWidget {
  const ChartCountPill({super.key, required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? EmrC.brand : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? EmrC.brand : EmrC.cardBorder),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: emrT(13, FontWeight.w600, selected ? Colors.white : EmrC.ink2)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: selected ? Colors.white.withValues(alpha: .25) : EmrC.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count', style: emrT(11, FontWeight.w700, selected ? Colors.white : EmrC.ink3)),
            ),
          ]),
        ),
      );
}


/// A date filter for the chart tables: a preset ("Last 30 days") or a
/// custom range. [range] runs from the start of its first day to the end of
/// its last day.
class ChartDateFilter {
  const ChartDateFilter(this.label, this.range);
  final String label;
  final DateTimeRange range;

  /// The last [days] days, today included.
  factory ChartDateFilter.lastDays(int days, {DateTime? now}) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    return ChartDateFilter('Last $days days',
        DateTimeRange(start: today.subtract(Duration(days: days - 1)), end: today));
  }

  factory ChartDateFilter.custom(DateTimeRange r) {
    final start = DateUtils.dateOnly(r.start);
    final end = DateUtils.dateOnly(r.end);
    final label = start == end ? usDate(start) : '${usDate(start)} – ${usDate(end)}';
    return ChartDateFilter(label, DateTimeRange(start: start, end: end));
  }

  /// Just one day, labelled "Dec 5, 2026" (the one-click date chips).
  factory ChartDateFilter.day(DateTime d) {
    final day = DateUtils.dateOnly(d);
    return ChartDateFilter(usDateText(day), DateTimeRange(start: day, end: day));
  }

  /// True when this filter is exactly the one day [d].
  bool isDay(DateTime d) {
    final day = DateUtils.dateOnly(d);
    return range.start == day && range.end == day;
  }

  /// True when [d] falls on a day inside the range. No date → false.
  /// Chart dates are wall-clock values (ClinicTime): compared as sent,
  /// never converted with toLocal().
  bool contains(DateTime? d) {
    if (d == null) return false;
    final day = DateUtils.dateOnly(d);
    return !day.isBefore(range.start) && !day.isAfter(range.end);
  }
}

/// Date filter pill, in the same look as [ChartCountPill]: "Date" with a
/// calendar icon; tap → Last 7 / 30 / 90 days or Custom range. When a filter
/// is set the pill turns blue, shows it, and has an × to clear it.
class ChartDateFilterChip extends StatelessWidget {
  const ChartDateFilterChip({super.key, required this.value, required this.onChanged});
  final ChartDateFilter? value;
  final ValueChanged<ChartDateFilter?> onChanged;

  static const _custom = -1;

  Future<void> _pickCustom(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: value?.range,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Select date range',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: EmrC.brand),
        ),
        // A dialog-sized picker, not full screen on the web.
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 600),
            child: child,
          ),
        ),
      ),
    );
    if (picked != null) onChanged(ChartDateFilter.custom(picked));
  }

  @override
  Widget build(BuildContext context) {
    final selected = value != null;
    final fg = selected ? Colors.white : EmrC.ink2;
    return PopupMenuButton<int>(
      tooltip: 'Filter by date',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: EmrC.cardBorder),
      ),
      onSelected: (days) => days == _custom
          ? _pickCustom(context)
          : onChanged(ChartDateFilter.lastDays(days)),
      itemBuilder: (_) => [
        for (final d in const [7, 30, 90])
          PopupMenuItem(
            value: d,
            height: 36,
            child: Text('Last $d days',
                style: emrT(13, value?.label == 'Last $d days' ? FontWeight.w700 : FontWeight.w500,
                    value?.label == 'Last $d days' ? EmrC.brand : EmrC.ink2)),
          ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem(
          value: _custom,
          height: 36,
          child: Row(children: [
            const Icon(Icons.date_range_outlined, size: 16, color: EmrC.brand),
            const SizedBox(width: 8),
            Text('Custom range…', style: emrT(13, FontWeight.w500, EmrC.ink2)),
          ]),
        ),
      ],
      child: Container(
        padding: EdgeInsets.fromLTRB(12, 7, selected ? 6 : 14, 7),
        decoration: BoxDecoration(
          color: selected ? EmrC.brand : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? EmrC.brand : EmrC.cardBorder),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.calendar_today_outlined, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(value?.label ?? 'Date', style: emrT(13, FontWeight.w600, fg)),
          if (selected) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: 'Clear date filter',
              child: InkWell(
                onTap: () => onChanged(null),
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 18, color: fg),
          ],
        ]),
      ),
    );
  }
}
