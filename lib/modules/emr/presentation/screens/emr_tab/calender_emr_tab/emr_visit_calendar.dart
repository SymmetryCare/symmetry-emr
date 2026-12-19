import 'dart:async';

import 'package:calendar_view/calendar_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

// A port of RIS's visit calendar (symmetry-ris:
// sm_calender/widget/ris_visit_calendar.dart) for the EMR Calendar tab: the
// same calendar_view Week / Day grid, one card per time slot that groups the
// visits of that slot ("5 visits · 7:00 AM") with a compact row per visit
// (type tag, patient, status dot), the day header with its visit count, the
// toolbar with legend, count, Today and view switch, and RIS's deferred
// building of cards so a day with ~50 visits opens at once.
//
// What differs from RIS: the visits come from EMR's clinician calendar (the
// screen loads and keeps them per month), times are the clinic wall-clock
// ([ClinicTime]), the type tag is the visit type (the clinician calendar does
// not send a discipline), a tap opens EMR's visit details page, and there is
// a Month view (EMR's own grid, shown by the Calendar screen).

TextStyle _t(double size, [FontWeight weight = FontWeight.w400, Color color = EmrC.ink]) => emrT(size, weight, color);

String _time(DateTime d) => DateFormat('h:mm a').format(d);

/// One visit of the clinician calendar, as this calendar draws it.
class EmrCalVisit {
  final ClinicianCalendarVisitData raw;
  final int visitId;
  final String patientName;
  final String photoUrl;
  final String type;
  final String discipline;
  final Color disciplineColor;
  final String diagnosis;
  final DateTime start;
  final DateTime end;
  final EmrVisitStatus status;

  EmrCalVisit._(this.raw, this.visitId, this.patientName, this.photoUrl, this.type, this.discipline, this.disciplineColor, this.diagnosis, this.start, this.end,
      this.status);

  /// Null when the visit has no readable start. [withDiscipline] false
  /// leaves the discipline out (no badge is drawn for it).
  static EmrCalVisit? from(ClinicianCalendarVisitData v, {bool withDiscipline = true}) {
    final start = ClinicTime.parse(v.visiteDateTimeFrom);
    if (start == null) return null;
    var end = ClinicTime.parse(v.visitDateTimeTo) ?? start.add(const Duration(hours: 1));
    if (!end.isAfter(start)) end = start.add(const Duration(minutes: 30));
    return EmrCalVisit._(
      v,
      v.visitId ?? 0,
      v.patientName ?? '',
      v.patientImgUrl ?? '',
      v.visitTypeName ?? '',
      withDiscipline ? (v.discipline ?? '').trim() : '',
      emrDisciplineColor(v.disciplineColor),
      v.primaryDiagnosis ?? '',
      start,
      end,
      emrVisitStatus(completed: v.isVisitCompleted == true, missed: v.isVisitMissed == true, onWay: v.onWay == true),
    );
  }

  Color get color => emrStatusLook(status).color;

  /// Colour of the type tag (SOC, RECERT, ...).
  Color get tagColor {
    switch (type.toUpperCase()) {
      case 'SOC':
        return const Color(0xFF2E7D32);
      case 'RECERT':
        return const Color(0xFF1565C0);
      case 'PRN':
        return const Color(0xFF6A1B9A);
      case 'ROC':
        return const Color(0xFFBF360C);
      default:
        return EmrC.brand;
    }
  }
}

String _range(EmrCalVisit v) => '${_time(v.start)} – ${_time(v.end)}';

/// The Calendar tab's Week / Day calendar (RIS style).
class EmrVisitCalendar extends StatefulWidget {
  final List<ClinicianCalendarVisitData> visits;

  /// 'Day', 'Week' or 'Month' (Month is drawn by the screen, not here).
  final String view;
  final ValueChanged<String> onView;

  /// The day on screen, and a day picked or paged to.
  final DateTime day;
  final ValueChanged<DateTime> onDayChanged;

  /// A visit was tapped: open its details.
  final ValueChanged<int> onOpenVisit;

  /// The refresh button; null while loading.
  final VoidCallback? onRefresh;
  final bool loading;

  /// False hides the refresh button (a calendar of sample data has nothing
  /// to reload).
  final bool showRefresh;

  /// False hides the discipline badges: the clinician's own Calendar, where
  /// every visit is the clinician's discipline.
  final bool showDiscipline;

  /// Grid height of a minute: 1.6 (1 hour = 96 px) by default; the Calendar
  /// tab uses 2.0 so its one-hour cards fit the photo, three lines and the
  /// visit type.
  final double heightPerMinute;

  /// Drag & drop: a visit that [canMove] allows can be dragged to another
  /// day / time; on drop this is called with the visit and the new start
  /// (snapped to 15 minutes). Null: nothing moves.
  final void Function(ClinicianCalendarVisitData visit, DateTime start)? onMoveVisit;
  final bool Function(ClinicianCalendarVisitData visit)? canMove;

  /// The pencil on a card that may move: change it to an exact date and
  /// time instead of dragging. Null: no pencil.
  final void Function(ClinicianCalendarVisitData visit)? onEditVisit;

  /// Visits at the same time side by side, each its own card (the patient
  /// calendar: every one can be seen, clicked and dragged). False (the
  /// Calendar tab): a time slot shows its first visit only.
  final bool sideBySide;

  const EmrVisitCalendar({
    super.key,
    required this.visits,
    required this.view,
    required this.onView,
    required this.day,
    required this.onDayChanged,
    required this.onOpenVisit,
    this.onRefresh,
    this.loading = false,
    this.showRefresh = true,
    this.showDiscipline = true,
    this.heightPerMinute = 1.6,
    this.onMoveVisit,
    this.canMove,
    this.onEditVisit,
    this.sideBySide = false,
  });

  @override
  State<EmrVisitCalendar> createState() => _EmrVisitCalendarState();
}

class _EmrVisitCalendarState extends State<EmrVisitCalendar> {
  final _VisitEvents _events = _VisitEvents();
  final Map<String, Widget> _tileMemo = {};
  List<EmrCalVisit> _visits = const [];
  String _signature = '';
  GlobalKey<WeekViewState<EmrCalVisit>> _weekKey = GlobalKey();
  GlobalKey<DayViewState<EmrCalVisit>> _dayKey = GlobalKey();
  late DateTime _day = widget.day;
  double? _anchor;

  double get _perMinute => widget.heightPerMinute;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant EmrVisitCalendar old) {
    super.didUpdateWidget(old);
    if (!identical(old.visits, widget.visits) || old.showDiscipline != widget.showDiscipline) _load();
    final d = DateTime(widget.day.year, widget.day.month, widget.day.day);
    if (d != _day) {
      _day = d;
      _jump(d);
    }
  }

  void _load() {
    final unsorted = [
      for (final v in widget.visits)
        if (EmrCalVisit.from(v, withDiscipline: widget.showDiscipline) case final c?) c
    ];
    // Stable sort: visits with the same start keep the API's order, so the
    // "first" visit of a slot is always the same one (List.sort is not stable).
    final indexed = [for (var i = 0; i < unsorted.length; i++) (i, unsorted[i])]
      ..sort((a, b) {
        final byStart = a.$2.start.compareTo(b.$2.start);
        return byStart != 0 ? byStart : a.$1.compareTo(b.$1);
      });
    final list = [for (final e in indexed) e.$2];
    final sig = list.map(_signatureOf).join(';');
    if (sig == _signature) return; // the same visits: nothing to redraw
    _signature = sig;
    _visits = list;
    if (_tileMemo.length > 3000) _tileMemo.clear();
    _events.replaceAll([
      for (final v in list)
        CalendarEventData<EmrCalVisit>(
          title: v.patientName,
          description: v.type,
          date: DateTime(v.start.year, v.start.month, v.start.day),
          startTime: v.start,
          endTime: v.end,
          color: v.color,
          event: v,
        ),
    ]);
    if (_anchor == null && list.isNotEmpty) {
      // Open just above the first visit; a fresh grid at that offset.
      _anchor = _scrollOffset;
      _weekKey = GlobalKey();
      _dayKey = GlobalKey();
    }
    if (mounted) setState(() {});
  }

  /// Just above the first visit (7 AM when there is none), so the visits are
  /// on screen without scrolling.
  double get _scrollOffset {
    int? minute;
    for (final v in _visits) {
      final m = v.start.hour * 60 + v.start.minute;
      if (minute == null || m < minute) minute = m;
    }
    return ((minute ?? 7 * 60) - 30).clamp(0, 24 * 60).toDouble() * _perMinute;
  }

  void _jump(DateTime d) {
    _weekKey.currentState?.jumpToWeek(d);
    _dayKey.currentState?.jumpToDate(d);
  }

  @override
  void dispose() {
    _events.dispose();
    super.dispose();
  }

  void _paged(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    if (d == _day) return;
    _day = d;
    widget.onDayChanged(d);
  }

  void _open(EmrCalVisit v) => widget.onOpenVisit(v.visitId);

  EventArranger<EmrCalVisit> get _arranger => widget.sideBySide
      ? const SideEventArranger<EmrCalVisit>()
      : const MergeEventArranger<EmrCalVisit>();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final day = widget.view == 'Day';
      final count = _countInView();
      return Container(
        color: Colors.white,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Toolbar(
            view: widget.view,
            onView: widget.onView,
            onToday: () {
              final n = ClinicTime.today();
              _day = n;
              _jump(n);
              widget.onDayChanged(n);
            },
            count: count,
            day: day,
            onRefresh: widget.loading ? null : widget.onRefresh,
            showRefresh: widget.showRefresh,
            narrow: box.maxWidth < 1000,
          ),
          Expanded(
            child: CalendarControllerProvider<EmrCalVisit>(
              controller: _events,
              child: day ? _dayView(box.maxWidth) : _weekView(box.maxWidth),
            ),
          ),
        ]),
      );
    });
  }

  int _countInView() {
    if (widget.view == 'Day') {
      return _visits.where((v) => DateUtils.isSameDay(v.start, _day)).length;
    }
    final monday = DateTime(_day.year, _day.month, _day.day - (_day.weekday - 1));
    final end = monday.add(const Duration(days: 7));
    return _visits.where((v) => !v.start.isBefore(monday) && v.start.isBefore(end)).length;
  }

  HeaderStyle get _headerStyle => HeaderStyle(
        decoration: const BoxDecoration(color: Color(0xffeaf4fb)),
        headerTextStyle: _t(15, FontWeight.w600),
        // ignore: deprecated_member_use
        leftIcon: const Icon(Icons.chevron_left, color: EmrC.ink2),
        // ignore: deprecated_member_use
        rightIcon: const Icon(Icons.chevron_right, color: EmrC.ink2),
      );

  Widget _timeLine(DateTime date) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Text(DateFormat('h a').format(date), textAlign: TextAlign.right, style: _t(11, FontWeight.w500, EmrC.ink3)),
      );

  Widget _weekView(double width) {
    return WeekView<EmrCalVisit>(
      key: _weekKey,
      controller: _events,
      width: width,
      initialDay: _day,
      minDay: DateTime(2000),
      maxDay: DateTime(2100),
      heightPerMinute: _perMinute,
      scrollOffset: _anchor ?? _scrollOffset,
      timeLineWidth: width < 900 ? 56 : 72,
      timeLineBuilder: _timeLine,
      eventArranger: _arranger,
      eventTileBuilder: _tile,
      weekDetectorBuilder: widget.onMoveVisit == null ? null : _dropColumn,
      showLiveTimeLineInAllDays: false,
      headerStringBuilder: (date, {secondaryDate}) => secondaryDate == null
          ? DateFormat('MMM d, yyyy').format(date)
          : '${DateFormat('MMM d').format(date)} – ${DateFormat('MMM d, yyyy').format(secondaryDate)}',
      headerStyle: _headerStyle,
      weekTitleHeight: 66,
      weekDayBuilder: _weekDay,
      onPageChange: (date, _) => _paged(date),
    );
  }

  Widget _dayView(double width) {
    return DayView<EmrCalVisit>(
      key: _dayKey,
      controller: _events,
      width: width,
      initialDay: _day,
      minDay: DateTime(2000),
      maxDay: DateTime(2100),
      heightPerMinute: _perMinute,
      scrollOffset: _anchor ?? _scrollOffset,
      timeLineWidth: width < 900 ? 56 : 72,
      timeLineBuilder: _timeLine,
      eventArranger: _arranger,
      eventTileBuilder: _tile,
      dayDetectorBuilder: widget.onMoveVisit == null ? null : _dropColumn,
      dateStringBuilder: (date, {secondaryDate}) => DateFormat('EEEE, MMM d, yyyy').format(date),
      headerStyle: _headerStyle,
      onPageChange: (date, _) => _paged(date),
    );
  }

  Widget _weekDay(DateTime date) {
    final now = ClinicTime.now();
    final today = DateUtils.isSameDay(date, now);
    final count = _visits.where((v) => DateUtils.isSameDay(v.start, date)).length;
    return Tooltip(
      message: '$count visit${count == 1 ? '' : 's'}',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(DateFormat('EEE').format(date).toUpperCase(), style: _t(12, FontWeight.w600, EmrC.ink3)),
          const SizedBox(width: 6),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: today ? EmrC.brand : Colors.transparent, shape: BoxShape.circle),
            child: Text('${date.day}', style: _t(14, FontWeight.w700, today ? Colors.white : EmrC.ink)),
          ),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: const Color(0xffeaf4fb), borderRadius: BorderRadius.circular(999)),
              child: Text('$count', style: _t(11, FontWeight.w700, EmrC.brand)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _tile(DateTime date, List<CalendarEventData<EmrCalVisit>> events, Rect boundary, DateTime start, DateTime end) {
    final visits = [
      for (final e in events)
        if (e.event != null) e.event!
    ]..sort((a, b) {
        // Same start: keep the loaded (API) order, see _load.
        final byStart = a.start.compareTo(b.start);
        return byStart != 0 ? byStart : _visits.indexOf(a).compareTo(_visits.indexOf(b));
      });
    if (visits.isEmpty) return const SizedBox.shrink();
    // TODO(calendar): temporary - when several visits share a time slot, only
    // the first (earliest) one is shown and the rest are hidden. Restore the
    // grouped slot card ("N visits · time" + one row per visit, see
    // _ManyVisits) by switching back to the commented code below.
    // final key = '${boundary.width.round()}x${boundary.height.round()}|${visits.map(_signatureOf).join(';')}';
    // return _tileMemo[key] ??= _SlotCard(
    //   visits: visits,
    //   height: boundary.height,
    //   width: boundary.width,
    //   onOpen: _open,
    //   onOpenSlot: (list) => _showSlotVisits(context, list),
    // );
    final shownVisits = visits.take(1).toList();
    // The slot's box runs to the latest end of all its visits; the card covers
    // only the shown visit's own start-end (at least 15 min), from the top.
    final first = shownVisits.first;
    final ownMinutes = first.end.difference(first.start).inMinutes.clamp(15, 24 * 60);
    final cardHeight = (ownMinutes * _perMinute).clamp(0.0, boundary.height).toDouble();
    final key = '${boundary.width.round()}x${cardHeight.round()}|${shownVisits.map(_signatureOf).join(';')}';
    final movable = widget.onMoveVisit != null && (widget.canMove?.call(first.raw) ?? true);
    return _tileMemo['$key|$movable'] ??= Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        height: cardHeight,
        width: boundary.width,
        child: _dropOnTile(
          first,
          _draggable(
            first,
            movable,
            _withPencil(
              first,
              movable,
              _SlotCard(
                visits: shownVisits,
                height: cardHeight,
                width: boundary.width,
                onOpen: _open,
                onOpenSlot: (list) => _showSlotVisits(context, list),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A pencil at the card's bottom right (a card that may move, when
  /// [EmrVisitCalendar.onEditVisit] is set): type an exact date and time.
  Widget _withPencil(EmrCalVisit v, bool movable, Widget card) {
    if (!movable || widget.onEditVisit == null) return card;
    return Stack(children: [
      Positioned.fill(child: card),
      Positioned(
        right: 3,
        bottom: 3,
        child: Tooltip(
          message: 'Change date / time',
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => widget.onEditVisit?.call(v.raw),
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(Icons.edit_outlined, size: 13, color: EmrC.brand),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  /// A card that can be picked up (drag & drop); the card stays faded in
  /// place while it is dragged.
  Widget _draggable(EmrCalVisit v, bool movable, Widget card) {
    if (!movable) return card;
    return Draggable<EmrCalVisit>(
      data: v,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _DragFeedback(v),
      childWhenDragging: Opacity(opacity: .35, child: card),
      child: MouseRegion(cursor: SystemMouseCursors.grab, child: card),
    );
  }

  /// Dropped on another visit's card: the visit moves to that card's start.
  Widget _dropOnTile(EmrCalVisit target, Widget child) {
    final move = widget.onMoveVisit;
    if (move == null) return child;
    return DragTarget<EmrCalVisit>(
      onWillAcceptWithDetails: (d) => d.data.visitId != target.visitId,
      onAcceptWithDetails: (d) => move(d.data.raw, target.start),
      builder: (_, hovering, __) => hovering.isEmpty
          ? child
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: EmrC.brand, width: 2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: child,
            ),
    );
  }

  /// A day column of the Day / Week grid that takes a dropped visit; the
  /// drop's height there is its new start.
  Widget _dropColumn({
    required DateTime date,
    required double height,
    required double width,
    required double heightPerMinute,
    required MinuteSlotSize minuteSlotSize,
  }) =>
      _DropColumn(
        date: date,
        height: height,
        width: width,
        perMinute: heightPerMinute,
        onDrop: (v, start) => widget.onMoveVisit?.call(v.raw, start),
      );

  void _showSlotVisits(BuildContext context, List<EmrCalVisit> visits) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 520, maxHeight: MediaQuery.of(ctx).size.height * .8),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(children: [
                Expanded(
                  child: Text(
                    '${visits.length} visits · ${DateFormat('EEE, MMM d').format(visits.first.start)}, ${_time(visits.first.start)}',
                    style: _t(16, FontWeight.w600),
                  ),
                ),
                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: EmrC.ink3)),
              ]),
            ),
            const Divider(height: 1, color: EmrC.line),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: visits.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: EmrC.line, indent: 20, endIndent: 20),
                itemBuilder: (_, i) {
                  final v = visits[i];
                  final look = emrStatusLook(v.status);
                  return ListTile(
                    onTap: () {
                      Navigator.pop(ctx);
                      _open(v);
                    },
                    leading: EmrAvatar(url: v.photoUrl, name: v.patientName, radius: 20, color: v.color),
                    title: Row(children: [
                      if (v.discipline.isNotEmpty) ...[_Badge(v.discipline, v.disciplineColor), const SizedBox(width: 6)],
                      Expanded(child: Text(v.patientName, style: _t(14, FontWeight.w600))),
                    ]),
                    subtitle: Text('${_range(v)}${v.type.isNotEmpty ? ' · ${v.type}' : ''}',
                        style: _t(12, FontWeight.w400, EmrC.ink2)),
                    trailing: EmrChip(look.label, look.color),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The minute of the day at [dy] px down a day column, snapped to 15
/// minutes and kept inside the day.
int dropMinute(double dy, double perMinute, {int length = 15}) {
  final raw = perMinute <= 0 ? 0.0 : dy / perMinute;
  final snapped = (raw / 15).round() * 15;
  return snapped.clamp(0, 24 * 60 - length.clamp(15, 24 * 60)).toInt();
}

/// One day column that takes a dropped visit: while one hovers it, a ghost
/// card shows where (and at what time) it would land.
class _DropColumn extends StatefulWidget {
  final DateTime date;
  final double height;
  final double width;
  final double perMinute;
  final void Function(EmrCalVisit visit, DateTime start) onDrop;
  const _DropColumn(
      {required this.date, required this.height, required this.width, required this.perMinute, required this.onDrop});

  @override
  State<_DropColumn> createState() => _DropColumnState();
}

class _DropColumnState extends State<_DropColumn> {
  int? _minute;

  /// Auto-scroll while a visit is held near the top / bottom of the grid,
  /// so hours off screen can be reached.
  ScrollableState? _scrollable;
  Timer? _scrollTimer;
  double _scrollSpeed = 0;
  Offset? _pointer;
  EmrCalVisit? _held;

  static const _edge = 56.0;
  static const _maxSpeed = 18.0;

  /// Pixels a frame to scroll for a pointer [dy] px down a viewport
  /// [height] tall: negative (up) near the top, positive near the bottom.
  static double scrollSpeedAt(double dy, double height) {
    if (dy < _edge) return -(4 + (_edge - dy.clamp(0, _edge)) / _edge * _maxSpeed);
    if (dy > height - _edge) {
      return 4 + (dy.clamp(height - _edge, height) - (height - _edge)) / _edge * _maxSpeed;
    }
    return 0;
  }

  void _follow(Offset global, EmrCalVisit v) {
    _pointer = global;
    _held = v;
    final box = _scrollable?.context.findRenderObject() as RenderBox?;
    _scrollSpeed = box == null || !box.hasSize ? 0 : scrollSpeedAt(box.globalToLocal(global).dy, box.size.height);
    if (_scrollSpeed == 0) {
      _stopScroll();
    } else {
      _scrollTimer ??= Timer.periodic(const Duration(milliseconds: 16), (_) => _scrollTick());
    }
  }

  void _scrollTick() {
    final position = _scrollable?.position;
    if (position == null || !mounted) return _stopScroll();
    final to = (position.pixels + _scrollSpeed).clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if (to == position.pixels) return;
    position.jumpTo(to);
    // The pointer holds still while the grid moves: the ghost follows.
    final p = _pointer, v = _held;
    if (p != null && v != null) {
      final m = _minuteAt(p, v);
      if (m != _minute) setState(() => _minute = m);
    }
  }

  void _stopScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = null;
  }

  @override
  void dispose() {
    _stopScroll();
    super.dispose();
  }

  int _minuteAt(Offset global, EmrCalVisit v) {
    final box = context.findRenderObject() as RenderBox?;
    final dy = box == null ? 0.0 : box.globalToLocal(global).dy;
    return dropMinute(dy, widget.perMinute, length: v.end.difference(v.start).inMinutes);
  }

  DateTime _at(int minute) => DateTime(widget.date.year, widget.date.month, widget.date.day, minute ~/ 60, minute % 60);

  @override
  Widget build(BuildContext context) {
    _scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
    return DragTarget<EmrCalVisit>(
      onMove: (d) {
        _follow(d.offset, d.data);
        final m = _minuteAt(d.offset, d.data);
        if (m != _minute) setState(() => _minute = m);
      },
      onLeave: (_) {
        _stopScroll();
        setState(() => _minute = null);
      },
      onAcceptWithDetails: (d) {
        _stopScroll();
        final m = _minuteAt(d.offset, d.data);
        setState(() => _minute = null);
        widget.onDrop(d.data, _at(m));
      },
      builder: (_, hovering, __) {
        final v = hovering.isEmpty ? null : hovering.first;
        final m = _minute;
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: v == null || m == null
              ? null
              : Stack(children: [
                  Positioned(
                    top: m * widget.perMinute,
                    left: 2,
                    right: 2,
                    height: (v.end.difference(v.start).inMinutes.clamp(15, 24 * 60) * widget.perMinute).toDouble(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      alignment: Alignment.topLeft,
                      decoration: BoxDecoration(
                        color: EmrC.brand.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: EmrC.brand, width: 1.5),
                      ),
                      child: Text(_time(_at(m)),
                          maxLines: 1, overflow: TextOverflow.clip, style: _t(11, FontWeight.w700, EmrC.brand)),
                    ),
                  ),
                ]),
        );
      },
    );
  }
}

/// The card under the pointer while a visit is dragged.
class _DragFeedback extends StatelessWidget {
  final EmrCalVisit v;
  const _DragFeedback(this.v);

  @override
  Widget build(BuildContext context) => Material(
        elevation: 6,
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 190,
          padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border(left: BorderSide(color: v.color, width: 4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            EmrAvatar(url: v.photoUrl, name: v.patientName, radius: 12, color: v.color),
            const SizedBox(width: 6),
            if (v.discipline.isNotEmpty) ...[_Badge(v.discipline, v.disciplineColor), const SizedBox(width: 4)],
            Flexible(
              child: Text(v.patientName, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12, FontWeight.w700)),
            ),
          ]),
        ),
      );
}

// ───────────────────────────── toolbar ─────────────────────────────

class _Toolbar extends StatelessWidget {
  final String view;
  final ValueChanged<String> onView;
  final VoidCallback onToday;
  final int count;
  final bool day;
  final VoidCallback? onRefresh;
  final bool showRefresh;
  final bool narrow;
  const _Toolbar({
    required this.view,
    required this.onView,
    required this.onToday,
    required this.count,
    required this.day,
    required this.onRefresh,
    required this.showRefresh,
    required this.narrow,
  });

  @override
  Widget build(BuildContext context) {
    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      Text('$count visit${count == 1 ? '' : 's'} ${day ? 'today' : 'this week'}', style: _t(12, FontWeight.w500, EmrC.ink3)),
      const SizedBox(width: 4),
      if (showRefresh)
        IconButton(
          tooltip: 'Refresh visits',
          onPressed: onRefresh,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.refresh, size: 18, color: EmrC.ink2),
        ),
      const SizedBox(width: 4),
      EmrTodayButton(onPressed: onToday),
      const SizedBox(width: 8),
      EmrSegmented(options: const ['Day', 'Week', 'Month'], value: view, onChanged: onView),
    ]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [controls, const SizedBox(height: 8), const EmrStatusLegend()])
          : Row(children: [const Expanded(child: EmrStatusLegend()), controls]),
    );
  }
}

// ───────────────────────────── cards ──────────────────────────────

class _SlotCard extends StatelessWidget {
  final List<EmrCalVisit> visits;
  final double height;
  final double width;
  final ValueChanged<EmrCalVisit> onOpen;
  final ValueChanged<List<EmrCalVisit>> onOpenSlot;
  const _SlotCard(
      {required this.visits, required this.height, required this.width, required this.onOpen, required this.onOpenSlot});

  @override
  Widget build(BuildContext context) {
    final first = visits.first;
    final single = visits.length == 1;
    return Container(
      margin: const EdgeInsets.fromLTRB(2, 1, 2, 1),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: (single ? first.color : EmrC.brand).withValues(alpha: .35)),
        boxShadow: const [BoxShadow(color: Color(0x14101828), blurRadius: 3, offset: Offset(0, 1))],
      ),
      clipBehavior: Clip.antiAlias,
      child: single ? _single(context, first) : _ManyVisits(visits: visits, height: height, width: width, onOpen: onOpen, onOpenSlot: onOpenSlot),
    );
  }

  Widget _single(BuildContext context, EmrCalVisit v) {
    return _Deferred(
      key: ValueKey('${_signatureOf(v)}|${height.round()}'),
      placeholder: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(width: 4, color: v.color),
        const Expanded(child: ColoredBox(color: Color(0xfff6f8fb))),
      ]),
      builder: () => _singleContent(v),
    );
  }

  Widget _singleContent(EmrCalVisit v) {
    final tooltip = '${v.patientName} · ${_range(v)}${v.type.isNotEmpty ? ' · ${v.type}' : ''}';
    if (height < 48) return _compactContent(v, tooltip);
    // Lines are added only while they fit: the card's height less its
    // margin, border and padding (2 + 2 + 6 + 4), then name 18 and time 16
    // (always), diagnosis 3 + 16, visit type 5 + 16.
    var room = height - 14 - 18 - 16;
    bool fits(double h) {
      if (room < h) return false;
      room -= h;
      return true;
    }

    final showDiagnosis = fits(19);
    final showType = showDiagnosis && v.type.isNotEmpty && fits(21);
    final photo = width >= 110;
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: _Tap(
        onTap: () => onOpen(v),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: v.color),
          if (photo)
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 7, 0, 0),
              child: Align(
                alignment: Alignment.topCenter,
                // A little smaller in narrow columns, so the time fits.
                child: EmrAvatar(url: v.photoUrl, name: v.patientName, radius: width < 180 ? 12 : 15, color: v.color),
              ),
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(photo ? 7 : 6, 6, 6, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (v.discipline.isNotEmpty && !showDiagnosis) ...[_Badge(v.discipline, v.disciplineColor), const SizedBox(width: 4)],
                  Expanded(
                    child: Text(v.patientName, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12.5, FontWeight.w700)),
                  ),
                  const SizedBox(width: 5),
                  _Dot(8, v.color),
                ]),
                // Compact ("10:30–11:30 AM") so it fits narrow columns too.
                Text(emrCompactRange(v.start, v.end),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11, FontWeight.w500, EmrC.ink3)),
                if (showDiagnosis) ...[
                  const SizedBox(height: 3),
                  Row(children: [
                    if (v.discipline.isNotEmpty) _Badge(v.discipline, v.disciplineColor),
                    if (v.discipline.isNotEmpty) const SizedBox(width: 4),
                    Expanded(
                      child: Text(v.diagnosis,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11, FontWeight.w500, EmrC.ink2)),
                    ),
                  ]),
                ],
                if (showType) ...[
                  const SizedBox(height: 5),
                  _TypeTag(v.type, v.tagColor),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  /// A short card (e.g. a 15-min visit): small photo, then the name with the
  /// time under it, both tight so they fit 26 px. Shorter still (under 28 px
  /// of slot), one line: the name with the start time after it.
  Widget _compactContent(EmrCalVisit v, String tooltip) {
    final twoLines = height >= 28;
    final name = _t(12, FontWeight.w700).copyWith(height: 1.15);
    final time = _t(10, FontWeight.w500, EmrC.ink3).copyWith(height: 1.15);
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 400),
      child: _Tap(
        onTap: () => onOpen(v),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: v.color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                // One line holds name, time and maybe a badge: the photo
                // only with room to spare, so the name stays readable.
                if (twoLines ? width >= 90 : width >= 240) ...[
                  EmrAvatar(url: v.photoUrl, name: v.patientName, radius: height >= 40 ? 13 : 11, color: v.color),
                  const SizedBox(width: 5),
                ],
                if (v.discipline.isNotEmpty) ...[_Badge(v.discipline, v.disciplineColor), const SizedBox(width: 4)],
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v.patientName, maxLines: 1, overflow: TextOverflow.ellipsis, style: name),
                    if (twoLines) Text(emrCompactRange(v.start, v.end), maxLines: 1, overflow: TextOverflow.ellipsis, style: time),
                  ]),
                ),
                if (!twoLines) ...[
                  const SizedBox(width: 4),
                  Text(_time(v.start), maxLines: 1, style: time),
                ],
                const SizedBox(width: 5),
                _Dot(8, v.color),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The visit type ("Revisit", "SOC"...) as a soft tag.
class _TypeTag extends StatelessWidget {
  final String text;
  final Color color;
  const _TypeTag(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(4)),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(10, FontWeight.w700, color)),
      );
}

class _Dot extends StatelessWidget {
  final double size;
  final Color color;
  const _Dot(this.size, this.color);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      );
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: _t(10, FontWeight.w700, Colors.white)),
      );
}

/// The body of a card holding several visits: a header ("12 visits ·
/// 9:00 AM"), a compact row per visit that fits, then "+N more". One pointer
/// area for the whole card works out which row is under the pointer (as in
/// RIS), which is much cheaper than a handler per row.
class _ManyVisits extends StatefulWidget {
  final List<EmrCalVisit> visits;
  final double height;
  final double width;
  final ValueChanged<EmrCalVisit> onOpen;
  final ValueChanged<List<EmrCalVisit>> onOpenSlot;
  const _ManyVisits(
      {required this.visits, required this.height, required this.width, required this.onOpen, required this.onOpenSlot});

  static const double header = 22;

  /// A row with the name and the time under it; a one-line row (name, start
  /// time after it) when the card is too short for every visit in two lines.
  static const double row = 30;
  static const double oneLineRow = 22;
  static const int rowsPerGroup = 8;

  @override
  State<_ManyVisits> createState() => _ManyVisitsState();
}

class _ManyVisitsState extends State<_ManyVisits> {
  int? _hovered;
  Offset? _down;

  List<EmrCalVisit> get _visits => widget.visits;

  bool get _twoLines => _ManyVisits.header + 4 + _visits.length * _ManyVisits.row <= widget.height;
  double get _rowH => _twoLines ? _ManyVisits.row : _ManyVisits.oneLineRow;

  int get _shown {
    final room = ((widget.height - _ManyVisits.header - 4) / _rowH).floor().clamp(0, _visits.length);
    return room >= _visits.length ? _visits.length : (room - 1).clamp(0, _visits.length);
  }

  int? _rowAt(double dy) {
    if (dy < _ManyVisits.header) return null;
    final i = ((dy - _ManyVisits.header) / _rowH).floor();
    return i >= 0 && i < _shown ? i : null;
  }

  void _hover(Offset p) {
    final i = _rowAt(p.dy);
    if (i != _hovered) setState(() => _hovered = i);
  }

  void _tap(Offset p) {
    final i = _rowAt(p.dy);
    if (i != null) {
      widget.onOpen(_visits[i]);
    } else {
      widget.onOpenSlot(_visits);
    }
  }

  Widget _row(EmrCalVisit v, bool hovered) {
    final row = SizedBox(
      height: _rowH,
      child: ColoredBox(
        color: hovered ? const Color(0xfff1f7fc) : Colors.transparent,
        child: Row(children: [
          Container(width: 3, color: v.color),
          const SizedBox(width: 5),
          if (widget.width > 90) ...[
            EmrAvatar(url: v.photoUrl, name: v.patientName, radius: 10, color: v.color),
            const SizedBox(width: 5),
          ],
          if (v.discipline.isNotEmpty && widget.width > 110) ...[_Badge(v.discipline, v.disciplineColor), const SizedBox(width: 4)],
          // Every row shows its time: under the name, or after it.
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v.patientName,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11.5, FontWeight.w600).copyWith(height: 1.15)),
              if (_twoLines)
                Text(emrCompactRange(v.start, v.end),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(10, FontWeight.w500, EmrC.ink3).copyWith(height: 1.15)),
            ]),
          ),
          if (!_twoLines) ...[
            const SizedBox(width: 4),
            Text(_time(v.start), maxLines: 1, style: _t(10, FontWeight.w500, EmrC.ink3)),
          ],
          const SizedBox(width: 5),
          _Dot(7, v.color),
          const SizedBox(width: 6),
        ]),
      ),
    );
    if (!hovered) return row;
    return Tooltip(
      message: '${v.patientName} · ${_range(v)}${v.type.isNotEmpty ? ' · ${v.type}' : ''}',
      waitDuration: const Duration(milliseconds: 400),
      child: row,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final more = _visits.length - shown;
    final hovered = _hovered;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onHover: (e) => _hover(e.localPosition),
      onExit: (_) {
        if (_hovered != null) setState(() => _hovered = null);
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _down = e.position,
        onPointerUp: (e) {
          final down = _down;
          _down = null;
          if (down != null && (e.position - down).distance < 8) _tap(e.localPosition);
        },
        onPointerCancel: (_) => _down = null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            height: _ManyVisits.header,
            color: const Color(0xffeaf4fb),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              const Icon(Icons.groups_2_outlined, size: 13, color: EmrC.brand),
              const SizedBox(width: 4),
              Expanded(
                child: Text('${_visits.length} visits · ${_time(_visits.first.start)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(11, FontWeight.w700, EmrC.brand)),
              ),
            ]),
          ),
          for (var g = 0; g < shown; g += _ManyVisits.rowsPerGroup)
            _Deferred(
              key: ValueKey('${_visits.skip(g).take((shown - g).clamp(0, _ManyVisits.rowsPerGroup)).map(_signatureOf).join(';')}'
                  '|${widget.width > 110}|${widget.width > 90}|$_twoLines'),
              placeholder: SizedBox(
                height: _rowH * (shown - g).clamp(0, _ManyVisits.rowsPerGroup),
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(8, 6, 24, 6),
                  child: ColoredBox(color: Color(0xfff3f6f9)),
                ),
              ),
              builder: () => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = g; i < g + (shown - g).clamp(0, _ManyVisits.rowsPerGroup); i++) _row(_visits[i], i == hovered),
              ]),
            ),
          if (more > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 2),
              child: Text('+$more more', style: _t(11, FontWeight.w700, EmrC.brand)),
            ),
        ]),
      ),
    );
  }
}

final Expando<String> _signatures = Expando<String>();
String _signatureOf(EmrCalVisit v) => _signatures[v] ??= [
      v.visitId,
      v.start.millisecondsSinceEpoch,
      v.end.millisecondsSinceEpoch,
      v.status.index,
      v.patientName,
      v.type,
      v.discipline,
      v.photoUrl.isEmpty ? '' : 'p',
    ].join('|');

/// The calendar's events, swapped in one go (see RIS `_VisitEvents`).
class _VisitEvents extends EventController<EmrCalVisit> {
  bool _quiet = false;

  void replaceAll(List<CalendarEventData<EmrCalVisit>> events) {
    _quiet = true;
    try {
      removeWhere((_) => true);
    } finally {
      _quiet = false;
    }
    addAll(events);
  }

  @override
  void notifyListeners() {
    if (!_quiet) super.notifyListeners();
  }
}

/// Part of a visit card built a little later than the calendar itself (RIS
/// `_Deferred` / `_DeferQueue`): a busy day has hundreds of rows, so each
/// starts as a cheap placeholder and is swapped for the real thing a batch
/// per frame, on-screen first.
class _Deferred extends StatefulWidget {
  final Widget placeholder;
  final Widget Function() builder;
  const _Deferred({super.key, required this.placeholder, required this.builder});

  @override
  State<_Deferred> createState() => _DeferredState();
}

class _DeferredState extends State<_Deferred> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _DeferQueue.add(this);
  }

  void _reveal() {
    if (mounted && !_ready) setState(() => _ready = true);
  }

  Rect? get _bounds {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) => _ready ? widget.builder() : widget.placeholder;
}

class _DeferQueue {
  static final List<_DeferredState> _waiting = [];
  static bool _scheduled = false;
  static int _batch = 40;
  static final Stopwatch _sinceLast = Stopwatch();

  static void add(_DeferredState item) {
    _waiting.add(item);
    _schedule();
  }

  static void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _run();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  static void _run() {
    _waiting.removeWhere((d) => !d.mounted || d._ready);
    if (_waiting.isEmpty) {
      _sinceLast
        ..stop()
        ..reset();
      return;
    }
    if (_sinceLast.isRunning) {
      final ms = _sinceLast.elapsedMilliseconds;
      if (ms > 50) {
        _batch = (_batch ~/ 2).clamp(8, 400);
      } else if (ms < 25) {
        _batch = (_batch * 3 ~/ 2).clamp(8, 400);
      }
    }
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    final screen = view == null ? null : Offset.zero & (view.physicalSize / view.devicePixelRatio);
    final onScreen = <_DeferredState>[];
    final offScreen = <_DeferredState>[];
    for (final d in _waiting) {
      final r = d._bounds;
      (screen != null && r != null && r.overlaps(screen) ? onScreen : offScreen).add(d);
    }
    final next = [...onScreen, ...offScreen].take(_batch).toSet();
    _waiting.removeWhere(next.contains);
    for (final d in next) {
      d._reveal();
    }
    _sinceLast
      ..reset()
      ..start();
    if (_waiting.isNotEmpty) _schedule();
  }
}

/// A tap on a tile answered at once (RIS `_Tap`): calendar_view's own
/// GestureDetector holds a tap back for the double-tap timeout.
class _Tap extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Tap({required this.onTap, required this.child});

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _down = e.position,
        onPointerUp: (e) {
          final down = _down;
          _down = null;
          if (down != null && (e.position - down).distance < 8) widget.onTap();
        },
        onPointerCancel: (_) => _down = null,
        child: widget.child,
      ),
    );
  }
}
