part of '../late_documentation_view.dart';

class _LateCalendar extends StatefulWidget {
  const _LateCalendar({
    required this.rows,
    required this.allVisits,
    required this.scale,
    required this.details,
    required this.dueLabel,
    required this.pending,
    this.onOpenPatient,
    this.onOpenForm,
  });

  final List<_LateRow> rows;
  final List<SummaryVisit> allVisits;
  final double scale;
  final _LoadDetails details;
  final String? Function(DateTime?) dueLabel;
  final bool pending;
  final ValueChanged<SummaryVisit>? onOpenPatient;
  final ValueChanged<SummaryVisit>? onOpenForm;

  @override
  State<_LateCalendar> createState() => _LateCalendarState();
}

class _LateCalendarState extends State<_LateCalendar>
    with AutomaticKeepAliveClientMixin {
  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static final _monthFormat = DateFormat('MMMM yyyy');
  DateTime? _picked;
  DateTime? _hoveredDay;
  final _detailScroll = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _detailScroll.dispose();
    super.dispose();
  }

  DateTime get _selected {
    final picked = _picked;
    if (picked != null) return picked;
    DateTime? latest;
    for (final visit in widget.allVisits) {
      final date = visit.documentDate;
      if (date != null && (latest == null || date.isAfter(latest))) {
        latest = date;
      }
    }
    return DateUtils.dateOnly(latest ?? ClinicTime.today());
  }

  void _select(DateTime date) {
    if (_detailScroll.hasClients) _detailScroll.jumpTo(0);
    setState(() {
      _picked = DateUtils.dateOnly(date);
      _hoveredDay = null;
    });
  }

  void _moveMonth(int delta) {
    final month = DateTime(_selected.year, _selected.month + delta);
    DateTime? first;
    for (final row in widget.rows) {
      final date = row.visit.documentDate;
      if (date != null &&
          DateUtils.isSameMonth(date, month) &&
          (first == null || date.isBefore(first))) {
        first = date;
      }
    }
    _select(first ?? month);
  }

  Future<void> _pickDate() async {
    final date = await CalendarDialogHelper.show(
        context: context, selectedDate: _selected);
    if (mounted && date != null) _select(date);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scale = widget.scale;
    final selected = _selected;
    final month = DateTime(selected.year, selected.month);
    final offset = month.weekday % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final weeks = (offset + days + 6) ~/ 7;
    final today = ClinicTime.today();
    final byDate = <DateTime, List<_LateRow>>{};
    for (final row in widget.rows) {
      final date = row.visit.documentDate;
      if (date != null) {
        byDate.putIfAbsent(DateUtils.dateOnly(date), () => []).add(row);
      }
    }
    final selectedRows = byDate[selected] ?? const [];
    final visitList = ListView.separated(
      key: ValueKey(
          '${widget.pending ? 'pending' : 'late'}-selected-date-visits'),
      controller: _detailScroll,
      primary: false,
      scrollDirection: Axis.vertical,
      itemCount: selectedRows.length,
      separatorBuilder: (_, __) => SizedBox(height: 10 * scale),
      itemBuilder: (_, index) => _detailTile(selectedRows[index]),
    );
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = math.max(constraints.maxWidth, 690 * scale);
        final calendar = SizedBox(
          width: width,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 76,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _monthBar(month),
                    SizedBox(height: 10 * scale),
                    ColoredBox(
                      color: _headerFill,
                      child: Row(
                        children: [
                          for (final day in _weekdays)
                            Expanded(
                              child: Padding(
                                padding:
                                    EdgeInsets.symmetric(vertical: 6 * scale),
                                child: Text(day,
                                    textAlign: TextAlign.center,
                                    style: _label(9 * scale,
                                        weight: FontWeight.w600)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    Expanded(
                      child: ListView.separated(
                        primary: false,
                        itemCount: weeks,
                        separatorBuilder: (_, __) =>
                            SizedBox(height: 8 * scale),
                        itemBuilder: (_, week) => Row(
                          children: [
                            for (var col = 0; col < 7; col++)
                              Expanded(
                                child: _dayCell(
                                  DateTime(month.year, month.month,
                                      week * 7 + col - offset + 1),
                                  month,
                                  selected,
                                  today,
                                  byDate,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 14 * scale),
              Expanded(
                flex: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 29 * scale,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Text(_dateFormat.format(selected),
                            style: _label(9 * scale, weight: FontWeight.w600)),
                      ),
                    ),
                    Expanded(
                      child: selectedRows.isEmpty
                          ? Center(
                              child: Text(
                                  widget.pending
                                      ? 'No pending visits on this date.'
                                      : 'No late visits on this date.',
                                  textAlign: TextAlign.center,
                                  style: _label(10 * scale)))
                          : widget.pending
                              ? visitList
                              : EmrScrollbar(
                                  controller: _detailScroll,
                                  scale: scale,
                                  child: visitList,
                                ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        return width == constraints.maxWidth
            ? calendar
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: calendar,
              );
      },
    );
  }

  Widget _monthBar(DateTime month) {
    final scale = widget.scale;
    return Material(
      color: const Color(0xFFF3F3F3),
      borderRadius: BorderRadius.circular(5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => _moveMonth(-1),
            padding: EdgeInsets.zero,
            constraints:
                BoxConstraints.tightFor(width: 25 * scale, height: 26 * scale),
            icon: Icon(Icons.chevron_left, size: 15 * scale, color: _blue),
          ),
          TextButton.icon(
            onPressed: _pickDate,
            icon: Icon(Icons.date_range_outlined, size: 13 * scale),
            label: Text(_monthFormat.format(month)),
            style: TextButton.styleFrom(
              foregroundColor: _blue,
              textStyle: _label(9 * scale),
              padding: EdgeInsets.symmetric(horizontal: 5 * scale),
              minimumSize: Size(0, 24 * scale),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => _moveMonth(1),
            padding: EdgeInsets.zero,
            constraints:
                BoxConstraints.tightFor(width: 25 * scale, height: 26 * scale),
            icon: Icon(Icons.chevron_right, size: 15 * scale, color: _blue),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(
    DateTime day,
    DateTime month,
    DateTime selected,
    DateTime today,
    Map<DateTime, List<_LateRow>> byDate,
  ) {
    final scale = widget.scale;
    final rows = byDate[day] ?? const <_LateRow>[];
    final count = rows.length;
    final current = day.month == month.month;
    final isSelected = day == selected;
    final isToday = day == today;
    // Hovering a day with visits flips it to the purple per-type breakdown,
    // in both Today's and Late Documentation.
    final hovered = _hoveredDay == day && count > 0;
    final kind = widget.pending ? 'pending' : 'late';
    return Semantics(
      label: _dateFormat.format(day),
      selected: isSelected,
      child: InkWell(
        key: ValueKey('$kind-day-${ClinicTime.ymd(day)}'),
        onTap: () => _select(day),
        onHover: count > 0
            ? (value) => setState(() {
                  if (value || _hoveredDay == day) {
                    _hoveredDay = value ? day : null;
                  }
                })
            : null,
        child: Container(
          height: 60 * scale,
          padding:
              EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 7 * scale),
          decoration: BoxDecoration(
            color: hovered
                ? const Color(0xFFF3EEFF)
                : isSelected
                    ? const Color(0xFFF0F8FC)
                    : Colors.white,
            border: hovered
                ? const Border(
                    left: BorderSide(color: Color(0xFF914FFF), width: 2))
                : Border.all(
                    color: isSelected ? const Color(0xFFACD9E8) : _rule,
                    width: .6),
          ),
          child: hovered
              ? _dayBreakdown(rows)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                          color: isToday ? _blue : Colors.transparent,
                          shape: BoxShape.circle),
                      child: Padding(
                        padding: EdgeInsets.all(3 * scale),
                        child: Text(
                            widget.pending && day.day == 1
                                ? DateFormat('MMMM d').format(day)
                                : '${day.day}',
                            style: _label(9 * scale,
                                color: isToday
                                    ? Colors.white
                                    : current
                                        ? _ink
                                        : const Color(0xFFAAAAAA))),
                      ),
                    ),
                    if (count > 0) ...[
                      // What room is left: a fixed gap overflowed the cell.
                      const Spacer(),
                      if (widget.pending && !current)
                        Text('‹ +$count more',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _label(8 * scale,
                                color: _blue, weight: FontWeight.w700))
                      else
                        Align(
                          alignment: Alignment.center,
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                  text: widget.pending
                                      ? 'Pending Visits '
                                      : 'Late Visits '),
                              TextSpan(
                                  text: '$count',
                                  style: _label(10 * scale,
                                      color: const Color(0xFFBD1313),
                                      weight: FontWeight.w700)),
                            ]),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _label(8 * scale),
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  /// The hovered day's visits counted by type (SOC / Recert / PRN, the rest
  /// as Pending or Late visits). Types come from the per-day visits API,
  /// else the visit's own type from the dashboard summary.
  Widget _dayBreakdown(List<_LateRow> rows) {
    return FutureBuilder<Map<int, PendingVisitItemData>>(
      // Rows without a visit have no day details.
      future: widget.details(rows
          .firstWhere((r) => !r.visit.isNonVisit, orElse: () => rows.first)
          .visit),
      builder: (_, snapshot) {
        final counts = <String, int>{};
        for (final row in rows) {
          final detail = row.matchDetails(snapshot.data);
          final (badge, _) =
              _badge(detail?.recordTypeName ?? row.visit.visitType);
          counts.update(badge, (count) => count + 1, ifAbsent: () => 1);
        }
        return Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (badge, label) in [
                ('SOC', 'SOC Visits'),
                ('RECERT', 'Recert Visits'),
                ('PRN', 'PRN Visits'),
                ('', widget.pending ? 'Pending Visits' : 'Late Visits'),
              ])
                if (counts.containsKey(badge))
                  Text('${counts[badge]} $label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _label(8 * widget.scale,
                          color: const Color(0xFF914FFF))),
            ],
          ),
        );
      },
    );
  }

  (String, Color) _badge(String type) {
    final normalized = type.trim().toLowerCase();
    return switch (normalized) {
      'soc' => ('SOC', const Color(0xFFFAB7B1)),
      'prn' => ('PRN', const Color(0xFFD9F58A)),
      _ when normalized.contains('start of care') => (
          'SOC',
          const Color(0xFFFAB7B1)
        ),
      _ when normalized.contains('recert') => (
          'RECERT',
          const Color(0xFFFFD58F)
        ),
      _ when normalized.contains('prn') => ('PRN', const Color(0xFFD9F58A)),
      _ => ('', widget.pending ? _headerFill : const Color(0xFFFAB7B1)),
    };
  }

  Widget _detailTile(_LateRow row) {
    final visit = row.visit;
    final scale = widget.scale;
    final from = visit.from;
    final to = visit.to;
    final time = from == null
        ? (visit.isNonVisit ? 'No visit' : '—')
        : '${ClinicTime.time12(from)}${to == null ? '' : '–${ClinicTime.time12(to)}'}';
    final due = widget.dueLabel(visit.dueAt);
    return FutureBuilder<Map<int, PendingVisitItemData>>(
      key: ValueKey('${widget.pending ? 'pending' : 'late'}-tile-${visit.rowKey}'),
      future: widget.details(visit),
      builder: (_, snapshot) {
        final detail = row.matchDetails(snapshot.data);
        final diagnosis = row.diagnosis.isEmpty
            ? detail?.primaryDiagnosis ?? ''
            : row.diagnosis;
        final type = detail?.recordTypeName ?? visit.visitType;
        final (badge, badgeColor) = _badge(type);
        final openPatient = widget.onOpenPatient == null
            ? null
            : () => widget.onOpenPatient!(visit);
        final progress = _LateProgress(
          percent: visit.completionPercentage ??
              detail?.reportedCompletionPercentage,
          size: 34 * scale,
          pending: widget.pending,
          onTap: widget.onOpenForm == null
              ? null
              : () => widget.onOpenForm!(visit),
        );
        final tile = Container(
          constraints: BoxConstraints(minHeight: 48 * scale),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _rule))),
          child: Row(
            children: [
              Tooltip(
                message: type,
                child: Container(
                  width: 8 * scale,
                  height: 48 * scale,
                  color: badgeColor,
                  alignment: Alignment.center,
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(badge,
                        style: _label(6 * scale, weight: FontWeight.w600)),
                  ),
                ),
              ),
              SizedBox(width: 7 * scale),
              // The photo and the name open the patient's chart; the rest
              // of the tile opens the visit note.
              EmrPatientLink(
                onTap: openPatient,
                child: _LateAvatar(
                    name: row.name, url: row.imgUrl, radius: 13 * scale),
              ),
              SizedBox(width: 8 * scale),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4 * scale),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmrPatientLink(
                        onTap: openPatient,
                        child: Text(row.name,
                            style: _label(9 * scale, weight: FontWeight.w600)),
                      ),
                      if (diagnosis.isNotEmpty)
                        Text(diagnosis, style: _label(8 * scale)),
                      Text(time, style: _label(8 * scale)),
                    ],
                  ),
                ),
              ),
              progress,
              SizedBox(width: 22 * scale),
            ],
          ),
        );
        // The patient opens the chart; anywhere else opens the visit note.
        // Was: EmrNoteFlip (tile flipped to its note), removed 12/09.
        final content = EmrDocRow(
          // Yellow / red as the billing deadline for the insurance nears.
          urgency: visit.billingUrgency,
          onTap: widget.onOpenForm == null
              ? null
              : () => widget.onOpenForm!(visit),
          child: tile,
        );
        return due == null ? content : Tooltip(message: due, child: content);
      },
    );
  }
}
