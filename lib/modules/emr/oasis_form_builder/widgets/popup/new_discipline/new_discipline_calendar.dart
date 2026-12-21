// Physician Order → "Add a New Discipline" → Submit: the episode calendar
// (ProHealth "Physician Order" calendar). Days 1-30 pink, 31-60 peach, days
// with a visit blue. An empty day opens the Add visit popup, a visit opens
// Edit. Save returns the order; Cancel drops the changes.
//
// Static UI: TODO(backend) load the episode and its visits, save the new
// disciplines' visits.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/app/services/time/visit_duration.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/app_bar.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import 'new_discipline_data.dart';
import 'new_discipline_widgets.dart';

const _kFirst30 = Color(0xFFFFEFEF);
const _kSecond30 = Color(0xFFFFF3E3);
const _kVisitDay = Color(0xFFDAEFF5);
const _kText = Color(0xFF3F3F3F);
const _kSoft = Color(0xFF6F6C6C);
const _kMuted = Color(0xFFBDBDBD);
const _kBlue = Color(0xFF0080B2);

final _time = DateFormat('h:mm a');
String fmtTime(TimeOfDay t) => _time.format(DateTime(2000, 1, 1, t.hour, t.minute));

const _months = [
  '', 'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

class NewDisciplineCalendarScreen extends StatefulWidget {
  const NewDisciplineCalendarScreen({
    super.key,
    required this.episode,
    required this.visits,
    required this.added,
    required this.existing,
  });

  final OrderEpisode episode;
  final List<OrderVisit> visits;
  final List<String> added;
  final List<ExistingDiscipline> existing;

  @override
  State<NewDisciplineCalendarScreen> createState() =>
      _NewDisciplineCalendarScreenState();
}

class _NewDisciplineCalendarScreenState
    extends State<NewDisciplineCalendarScreen> {
  late final List<OrderVisit> _visits = [...widget.visits];
  late int _nextId =
      _visits.fold<int>(0, (m, v) => v.id > m ? v.id : m) + 1;
  bool _changed = false;

  List<String> get _disciplines => [
        ...widget.existing.map((d) => d.code),
        ...widget.added,
      ];

  String _clinicianFor(String code) => widget.existing
      .firstWhere((d) => d.code == code,
          orElse: () => const ExistingDiscipline('', '', ''))
      .clinician;

  // ── Add / Edit ─────────────────────────────────────────────────────────────

  Future<void> _addOn(DateTime day) async {
    final result = await showDialog<VisitSlotResult>(
      context: context,
      builder: (_) => VisitSlotPopup(
        episode: widget.episode,
        disciplines: _disciplines,
        date: day,
        discipline: widget.added.first,
      ),
    );
    final r = result;
    if (r == null || r.cancelled || !mounted) return;
    setState(() {
      _visits.add(OrderVisit(
        id: _nextId++,
        date: r.date,
        start: r.start,
        end: r.end,
        discipline: r.discipline,
        clinician: _clinicianFor(r.discipline),
      ));
      _changed = true;
    });
  }

  Future<void> _edit(OrderVisit visit) async {
    final result = await showDialog<VisitSlotResult>(
      context: context,
      builder: (_) => VisitSlotPopup(
        episode: widget.episode,
        disciplines: _disciplines,
        date: visit.date,
        start: visit.start,
        end: visit.end,
        discipline: visit.discipline,
        editing: true,
      ),
    );
    final r = result;
    if (r == null || !mounted) return;
    setState(() {
      final i = _visits.indexWhere((v) => v.id == visit.id);
      if (i < 0) return;
      if (r.cancelled) {
        _visits.removeAt(i);
      } else {
        _visits[i] = visit.copyWith(
          date: r.date,
          start: r.start,
          end: r.end,
          discipline: r.discipline,
          clinician: r.discipline == visit.discipline
              ? visit.clinician
              : _clinicianFor(r.discipline),
        );
      }
      _changed = true;
    });
  }

  // ── Save / Cancel ──────────────────────────────────────────────────────────

  void _save() {
    final missing = [
      for (final code in widget.added)
        if (!_visits.any((v) => v.discipline == code)) code,
    ];
    if (missing.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (_) => StatusPopup.warning(
          'Add at least one visit for ${missing.join(', ')}: click an empty '
          'day on the calendar.',
          title: 'No visits yet',
        ),
      );
      return;
    }
    // TODO(backend): save the new disciplines and their visits.
    Navigator.of(context).pop(NewDisciplineOrder(
      added: widget.added,
      episode: widget.episode,
      visits: List.of(_visits),
    ));
  }

  Future<void> _cancel() async {
    if (!_changed) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Discard changes?',
        message: 'The visits you added or changed on this calendar will not be kept.',
        confirmText: 'Discard',
        cancelText: 'Keep editing',
        danger: true,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final numbers = visitNumbers(_visits);
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: PreferredSize(
          preferredSize: const Size(double.maxFinite, 100),
          child: ApplicationEmrAppBar(
            headingText: 'Physician Order',
            body: const [Expanded(child: SizedBox())],
          ),
        ),
        body: LayoutBuilder(builder: (context, box) {
          final side = box.maxWidth >= 1100
              ? 96.0
              : (box.maxWidth >= 700 ? 40.0 : 16.0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 12, side, 4),
                child: _topBar(side),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(side, 12, side, 24),
                  child: LayoutBuilder(builder: (context, c) {
                    const minWidth = 700.0;
                    final cal = _calendar(numbers);
                    if (c.maxWidth >= minWidth) return cal;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: minWidth, child: cal),
                    );
                  }),
                ),
              ),
              _bottomBar(),
            ],
          );
        }),
      ),
    );
  }

  Widget _topBar(double side) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: _cancel,
                icon: const Icon(Icons.arrow_back, size: 20, color: _kText),
              ),
              SizedBox(width: side > 70 ? side - 70 : 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add a New Discipline',
                      style: TextStyle(
                          fontSize: FontSize.s14,
                          fontWeight: FontWeight.w600,
                          color: ColorManager.mediumgrey)),
                  Text(
                      'Click an empty day to add a visit, or a visit to edit it.',
                      style: TextStyle(
                          fontSize: FontSize.s11,
                          color: ColorManager.mediumgrey)),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final code in _disciplines)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: disciplineColor(code), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text(
                        widget.added.contains(code) ? '$code (new)' : code,
                        style: TextStyle(
                            fontSize: FontSize.s11,
                            fontWeight: widget.added.contains(code)
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _kSoft)),
                  ],
                ),
            ],
          ),
        ],
      );

  Widget _calendar(Map<int, int> numbers) {
    final days = widget.episode.calendarDays();
    const headers = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      children: [
        Row(
          children: [
            for (final h in headers)
              Expanded(
                child: Center(
                  child: Text(h,
                      style: const TextStyle(fontSize: FontSize.s12, color: _kSoft)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (int w = 0; w < days.length ~/ 7; w++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (int i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _cell(days[w * 7 + i], numbers)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(DateTime day, Map<int, int> numbers) {
    final ep = widget.episode;
    final n = ep.dayNumber(day);
    final visits = _visits.where((v) => sameDay(v.date, day)).toList()
      ..sort((a, b) => (numbers[a.id] ?? 0) - (numbers[b.id] ?? 0));
    final inEpisode = n > 0;
    final bg = !inEpisode
        ? Colors.white
        : visits.isNotEmpty
            ? _kVisitDay
            : (n <= 30 ? _kFirst30 : _kSecond30);
    final shown = visits.take(2).toList();
    final more = visits.length - shown.length;
    final isToday = sameDay(day, ClinicTime.today());
    final dayText = day.day == 1 ? '${_months[day.month].substring(0, 3)} 1' : '${day.day}';
    final marker = n == 1
        ? 'Episode Starts'
        : n == 31
            ? 'Start of 2nd 30 days'
            : null;

    return Material(
      color: bg,
      child: InkWell(
        key: ValueKey('ndDay-${ClinicTime.ymd(day)}'),
        onTap: !inEpisode
            ? null
            : () => visits.isEmpty ? _addOn(day) : _edit(visits.first),
        hoverColor: Colors.black.withAlpha(8),
        child: Container(
          height: 92,
          padding: const EdgeInsets.fromLTRB(12, 8, 6, 4),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      isToday
                          ? Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                  color: _kBlue, shape: BoxShape.circle),
                              child: Text('${day.day}',
                                  style: const TextStyle(
                                      fontSize: FontSize.s11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white)),
                            )
                          : Text(dayText,
                              style: TextStyle(
                                  fontSize: FontSize.s13,
                                  color: inEpisode ? _kText : _kMuted)),
                      if (marker != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(marker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: FontSize.s10,
                                  fontWeight: FontWeight.w700,
                                  color: _kBlue)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final v in shown)
                    _VisitLabel(
                      visit: v,
                      number: numbers[v.id] ?? 0,
                      onTap: () => _edit(v),
                    ),
                ],
              ),
              if (inEpisode && visits.isNotEmpty)
                Positioned(
                  top: -6,
                  right: -4,
                  child: IconButton(
                    tooltip: 'Add another visit',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    onPressed: () => _addOn(day),
                    icon: const Icon(Icons.add, color: _kSoft),
                  ),
                ),
              if (more > 0)
                Positioned(
                  right: 2,
                  bottom: 0,
                  child: Text('+$more more',
                      style: const TextStyle(
                          fontSize: FontSize.s10, color: _kBlue)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 6,
                offset: const Offset(0, -2)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NdOutlinePill(
                key: const ValueKey('ndCalendarCancel'),
                text: 'Cancel',
                onPressed: _cancel),
            const SizedBox(width: 14),
            NdSolidPill(
                key: const ValueKey('ndCalendarSave'),
                text: 'Save',
                onPressed: _save),
          ],
        ),
      );
}

class _VisitLabel extends StatelessWidget {
  const _VisitLabel({
    required this.visit,
    required this.number,
    required this.onTap,
  });

  final OrderVisit visit;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final who = visit.clinician.isEmpty ? 'Unassigned' : visit.clinician;
    return Tooltip(
      message:
          '${visit.discipline} · ${fmtTime(visit.start)} - ${fmtTime(visit.end)} · $who',
      waitDuration: const Duration(milliseconds: 400),
      child: InkWell(
        key: ValueKey('ndVisit-${visit.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3, right: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Visit #$number | ${visit.discipline}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: FontSize.s10,
                      fontWeight: FontWeight.w700,
                      color: disciplineColor(visit.discipline))),
              Text(who,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: FontSize.s10,
                      fontStyle: visit.clinician.isEmpty
                          ? FontStyle.italic
                          : FontStyle.normal,
                      color: _kSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ADD / EDIT VISIT POPUP
// ─────────────────────────────────────────────────────────────────────────────

/// What the Add / Edit popup gave back. [cancelled] = "Cancel Visit" on Edit
/// (the visit is removed).
class VisitSlotResult {
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;
  final String discipline;
  final bool cancelled;
  const VisitSlotResult({
    required this.date,
    required this.start,
    required this.end,
    required this.discipline,
    this.cancelled = false,
  });
}

class VisitSlotPopup extends StatefulWidget {
  const VisitSlotPopup({
    super.key,
    required this.episode,
    required this.disciplines,
    required this.date,
    this.start = const TimeOfDay(hour: 8, minute: 0),
    TimeOfDay? end,
    this.discipline,
    this.editing = false,
  }) : end = end ?? const TimeOfDay(hour: 9, minute: 0);

  final OrderEpisode episode;
  final List<String> disciplines;
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;
  final String? discipline;
  final bool editing;

  @override
  State<VisitSlotPopup> createState() => _VisitSlotPopupState();
}

class _VisitSlotPopupState extends State<VisitSlotPopup> {
  late DateTime _date = widget.date;
  late TimeOfDay _start = widget.start;
  late TimeOfDay _end = widget.end;
  late String? _discipline = widget.discipline;
  String? _error;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.episode.start,
      lastDate: widget.episode.end,
    );
    if (d != null) setState(() => _date = dayOnly(d));
  }

  Future<void> _pickStart() async {
    final t = await showTimePicker(context: context, initialTime: _start);
    if (t == null) return;
    setState(() {
      _start = t;
      _end = t.defaultEnd;
      _error = null;
    });
  }

  Future<void> _pickEnd() async {
    final t = await showTimePicker(context: context, initialTime: _end);
    if (t == null) return;
    setState(() {
      _end = t;
      _error = null;
    });
  }

  void _submit() {
    if (_discipline == null) {
      setState(() => _error = 'Select a discipline.');
      return;
    }
    if (!endAfterStart(_start, _end)) {
      setState(() => _error = 'End Time must be after Start Time.');
      return;
    }
    Navigator.of(context).pop(VisitSlotResult(
      date: _date,
      start: _start,
      end: _end,
      discipline: _discipline!,
    ));
  }

  Future<void> _cancelVisit() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Cancel this visit?',
        message: 'The visit on ${usDate(_date)} will be taken off the calendar.',
        confirmText: 'Cancel Visit',
        cancelText: 'Keep',
        danger: true,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (yes != true || !mounted) return;
    Navigator.of(context).pop(VisitSlotResult(
      date: _date,
      start: _start,
      end: _end,
      discipline: _discipline ?? '',
      cancelled: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final timeError = _error != null && _error!.startsWith('End');
    return DialogueTemplate(
      width: 420,
      title: widget.editing ? 'Edit' : 'Add',
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: 22, top: 2),
      body: [
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field('Select Date', usDate(_date), Icons.calendar_month_outlined,
                  _pickDate, key: 'ndDate'),
              _field('Start Time', fmtTime(_start), Icons.timer_outlined,
                  _pickStart, key: 'ndStart'),
              _field('End Time', fmtTime(_end), Icons.timer_outlined, _pickEnd,
                  key: 'ndEnd', error: timeError),
              Text('Discipline', style: ndLabel()),
              const SizedBox(height: 6),
              NdDropdown(
                key: const ValueKey('ndVisitDiscipline'),
                value: _discipline,
                items: widget.disciplines,
                hint: 'Select discipline',
                error: _error != null && !timeError,
                onChanged: (v) => setState(() {
                  _discipline = v;
                  _error = null;
                }),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: TextStyle(
                        fontSize: FontSize.s11, color: ColorManager.red)),
              ],
            ],
          ),
        ),
      ],
      bottomButtons: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.editing
              ? NdOutlinePill(
                  key: const ValueKey('ndCancelVisit'),
                  text: 'Cancel Visit',
                  width: 110,
                  onPressed: _cancelVisit)
              : NdOutlinePill(
                  key: const ValueKey('ndCancel'),
                  text: 'Cancel',
                  width: 110,
                  onPressed: () => Navigator.of(context).pop()),
          const SizedBox(width: 14),
          NdSolidPill(
              key: const ValueKey('ndVisitSubmit'),
              text: 'Submit',
              width: 110,
              onPressed: _submit),
        ],
      ),
    );
  }

  Widget _field(String label, String value, IconData icon, VoidCallback onTap,
          {required String key, bool error = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ndLabel()),
            const SizedBox(height: 6),
            InkWell(
              key: ValueKey(key),
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color: error ? ColorManager.red : kNdFieldBorder),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(value, style: ndValue())),
                    Icon(icon, size: 20, color: kNdText),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
