import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_month_list_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/calender_emr_tab/emr_visit_calendar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// The patient's own calendar, opened from Upcoming Reassessments' "Open
/// Calendar". It shows every visit planned for the patient (all clinicians,
/// each with its discipline) so a therapist can see who is scheduled closest
/// to the reassessment due date and swap visits with the assistant if needed.
///
/// Day / Week are the Calendar tab's own calendar ([EmrVisitCalendar]); Month
/// is drawn like the Calendar tab's month grid and day list.
///
/// TODO(backend): visits are static sample data. Replace [_sampleVisits] with
/// the patient's scheduled + completed visits (all disciplines) once the
/// backend exposes a patient-calendar API, and open visit details on tap.
class PatientCalendarPopup extends StatefulWidget {
  const PatientCalendarPopup({
    super.key,
    required this.patientId,
    required this.patientName,
    this.mrn = '',
    this.imgUrl = '',
    this.dueDate,
  });

  final int patientId;
  final String patientName;
  final String mrn;
  final String imgUrl;

  /// The reassessment due date, highlighted on the calendar. Falls back to a
  /// sample date while the backend sends none.
  final DateTime? dueDate;

  /// Widget tests turn the sample portraits off: the photo cache needs
  /// device plugins a test run does not have.
  @visibleForTesting
  static bool useSamplePhotos = true;

  @override
  State<PatientCalendarPopup> createState() => _PatientCalendarPopupState();
}

const _teal = Color(0xFF0089B3);
const _visitDayBg = Color(0xFFEEF7EE); // Calendar tab: a day with visits
final _date = DateFormat('MM/dd/yyyy');

/// A sample clinician of the patient's care team.
class _Clinician {
  const _Clinician(
      this.name, this.discipline, this.role, this.color, this.photo);
  final String name;
  final String discipline;
  final String role;
  final String color;

  /// Sample portrait (the same placeholder service the profile screen uses).
  /// TODO(backend): the clinician's own photo URL.
  final String photo;

  /// "Jackie PTA": how the dashboard names the assigned clinician.
  String get short => '${name.split(' ').first} $discipline';
}

const _portraits = 'https://randomuser.me/api/portraits';
const _pt = _Clinician('Wiley Brooks', 'PT', 'Physical Therapist', '#2f80ed',
    '$_portraits/men/46.jpg');
const _pta = _Clinician('Jackie Lopez', 'PTA', 'Physical Therapist Assistant',
    '#9b51e0', '$_portraits/women/44.jpg');
const _ot = _Clinician('Maria Chen', 'OT', 'Occupational Therapist', '#f2994a',
    '$_portraits/women/68.jpg');
const _rn = _Clinician('Jerry Price', 'RN', 'Registered Nurse', '#15a37f',
    '$_portraits/men/32.jpg');

class _PatientCalendarPopupState extends State<PatientCalendarPopup> {
  late final DateTime _today = ClinicTime.today();
  late final DateTime _due = _dayOnly(
      widget.dueDate ?? _today.add(Duration(days: 2 + widget.patientId % 5)));

  /// 'Day', 'Week' or 'Month'; opens on Month for the overview around the
  /// due date.
  String _view = 'Month';

  /// The day on screen (Day / Week) and the day picked in Month.
  late DateTime _day = _due;

  late final List<ClinicianCalendarVisitData> _visits = _sampleVisits();
  final _clinicianOf = <int, _Clinician>{};

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// A believable plan of care: PT evaluation, then a PTA twice a week, OT
  /// once a week and a nurse every other week, around the due date.
  List<ClinicianCalendarVisitData> _sampleVisits() {
    final seed = widget.patientId.abs();
    final start = _due.subtract(Duration(days: 34 + seed % 3));
    final visits = <ClinicianCalendarVisitData>[];

    void add(_Clinician who, DateTime at, String type) {
      final id = visits.length + 1;
      final past = at.isBefore(_today);
      final missed = past && (id + seed) % 9 == 4;
      _clinicianOf[id] = who;
      visits.add(ClinicianCalendarVisitData(
        visitId: id,
        patientId: widget.patientId,
        // The patient is the same on every visit: the calendar names the
        // clinician instead.
        patientName: who.name,
        patientImgUrl: PatientCalendarPopup.useSamplePhotos ? who.photo : '',
        primaryDiagnosis: who.role,
        visitTypeName: type,
        discipline: who.discipline,
        disciplineColor: who.color,
        visiteDateTimeFrom: ClinicTime.toWire(at),
        visitDateTimeTo: ClinicTime.toWire(at.add(const Duration(hours: 1))),
        isVisitCompleted: past && !missed,
        isVisitMissed: missed,
      ));
    }

    DateTime at(int dayOffset, int hour, [int minute = 0]) =>
        DateTime(start.year, start.month, start.day + dayOffset, hour, minute);

    add(_pt, at(0, 9), 'Evaluation');
    for (var day = 2; day <= 52; day++) {
      final d = at(day, 0);
      switch (d.weekday) {
        case DateTime.monday || DateTime.thursday:
          add(_pta, at(day, 10 + (seed + day) % 4, (day % 2) * 30), 'Revisit');
        case DateTime.wednesday:
          add(_ot, at(day, 13, 30), 'Revisit');
        // Kept off the due date's week so the sample shows the meeting's
        // case: the PTA is the closest visit to the due date.
        case DateTime.tuesday
            when day % 14 < 7 && d.difference(_due).inDays.abs() > 3:
          add(_rn, at(day, 8, 30), 'Revisit');
      }
    }
    return visits;
  }

  DateTime? _startOf(ClinicianCalendarVisitData v) =>
      ClinicTime.parse(v.visiteDateTimeFrom);

  List<ClinicianCalendarVisitData> _on(DateTime day) => [
        for (final v in _visits)
          if (_startOf(v) case final s? when DateUtils.isSameDay(s, day)) v
      ]..sort((a, b) =>
          (a.visiteDateTimeFrom ?? '').compareTo(b.visiteDateTimeFrom ?? ''));

  /// The visit (not missed) nearest the due date.
  ClinicianCalendarVisitData? get _closestToDue {
    ClinicianCalendarVisitData? best;
    var bestGap = 1 << 30;
    for (final v in _visits) {
      final s = _startOf(v);
      if (s == null || v.isVisitMissed == true) continue;
      final gap = _dayOnly(s).difference(_due).inDays.abs();
      if (gap < bestGap) {
        best = v;
        bestGap = gap;
      }
    }
    return best;
  }

  void _setView(String view) => setState(() => _view = view);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
      ),
      child: SizedBox(
        width: (size.width * .88).clamp(640, 1240).toDouble(),
        height: (size.height * .9).clamp(460, 860).toDouble(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: _patientBar(),
              ),
            ),
            const Divider(height: 1, color: EmrC.line),
            const SizedBox(height: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: _view == 'Month'
                    ? _monthView()
                    : EmrVisitCalendar(
                        visits: _visits,
                        view: _view,
                        onView: _setView,
                        day: _day,
                        onDayChanged: (d) => setState(() => _day = d),
                        // TODO(backend): open the visit's details.
                        onOpenVisit: (_) {},
                        showRefresh: false,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => ColoredBox(
        color: _teal,
        child: SizedBox(
          height: 42,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Patient Calendar',
                  style: emrT(14, FontWeight.w600, Colors.white),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      );

  Widget _patientBar() {
    final closest = _closestToDue;
    final closestStart = closest == null ? null : _startOf(closest);
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmrAvatar(url: widget.imgUrl, name: widget.patientName, radius: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.patientName.isEmpty ? 'Patient' : widget.patientName,
                  style: emrT(15, FontWeight.w700),
                ),
                if (widget.mrn.isNotEmpty)
                  Text('MRN: ${widget.mrn}',
                      style: emrT(12, FontWeight.w500, EmrC.ink3)),
              ],
            ),
          ],
        ),
        _infoTile(
          icon: Icons.flag_outlined,
          color: EmrC.missed,
          label: 'Reassessment Due',
          value: _date.format(_due),
        ),
        _infoTile(
          icon: Icons.event_available_outlined,
          color: EmrC.brand,
          label: 'Closest Scheduled Visit',
          value: closest == null || closestStart == null
              ? 'Not Available'
              : '${_date.format(closestStart)} '
                  '(${_clinicianOf[closest.visitId]?.short ?? closest.patientName})',
        ),
      ],
    );
  }

  Widget _infoTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: .25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: emrT(10.5, FontWeight.w500, EmrC.ink2)),
                Text(value, style: emrT(12.5, FontWeight.w700, color)),
              ],
            ),
          ],
        ),
      );

  // ─────────────────────────────── Month ───────────────────────────────

  Widget _monthView() => LayoutBuilder(builder: (context, box) {
        final narrow = box.maxWidth < 1000;
        final controls = Row(mainAxisSize: MainAxisSize.min, children: [
          EmrDateNav(
            label: DateFormat('MMMM yyyy').format(_day),
            onPrev: () =>
                setState(() => _day = DateTime(_day.year, _day.month - 1, 1)),
            onNext: () =>
                setState(() => _day = DateTime(_day.year, _day.month + 1, 1)),
            width: 160,
          ),
          const SizedBox(width: 10),
          EmrTodayButton(onPressed: () => setState(() => _day = _today)),
        ]);
        final switcher = EmrSegmented(
          options: const ['Day', 'Week', 'Month'],
          value: _view,
          onChanged: _setView,
        );
        final legend = Wrap(spacing: 12, runSpacing: 6, children: [
          const EmrStatusLegend(),
          _legendBox(),
        ]);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [controls, const Spacer(), switcher]),
                        const SizedBox(height: 8),
                        legend,
                      ],
                    )
                  : Row(children: [
                      controls,
                      const SizedBox(width: 16),
                      Expanded(
                        child: Align(
                            alignment: Alignment.centerRight, child: legend),
                      ),
                      const SizedBox(width: 12),
                      switcher,
                    ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: _monthGrid()),
                    if (box.maxWidth > 820) ...[
                      const SizedBox(width: 6),
                      Expanded(flex: 2, child: _dayList()),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      });

  Widget _legendBox() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              border: Border.all(color: EmrC.missed, width: 1.6),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text('Reassessment due', style: emrT(12, FontWeight.w500, EmrC.ink2)),
        ],
      );

  Widget _monthGrid() {
    final first = DateTime(_day.year, _day.month);
    final lead = first.weekday % 7; // Sunday first, as on the Calendar tab
    final gridStart = DateTime(first.year, first.month, 1 - lead);
    final daysInMonth = DateTime(_day.year, _day.month + 1, 0).day;
    final weeks = ((lead + daysInMonth) / 7).ceil();
    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      children: [
        Row(
          children: [
            for (final n in names)
              Expanded(
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  color: Colors.blue.shade50,
                  child: Text(n,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700)),
                ),
              ),
          ],
        ),
        for (var w = 0; w < weeks; w++) ...[
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: _dayCell(DateTime(gridStart.year, gridStart.month,
                        gridStart.day + w * 7 + d)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _dayCell(DateTime day) {
    if (day.month != _day.month) {
      // Another month's day: greyed number only, as on the Calendar tab.
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        padding: const EdgeInsets.fromLTRB(11, 10, 6, 6),
        alignment: Alignment.topLeft,
        child: Text('${day.day}',
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black26)),
      );
    }
    final isToday = DateUtils.isSameDay(day, _today);
    final isDue = DateUtils.isSameDay(day, _due);
    final isSelected = DateUtils.isSameDay(day, _day);
    final visits = _on(day);
    return Material(
      color: isSelected
          ? EmrC.cardHeader
          : visits.isNotEmpty
              ? _visitDayBg
              : Colors.white,
      child: InkWell(
        onTap: () => setState(() => _day = day),
        hoverColor: EmrC.soft,
        child: Container(
          decoration: BoxDecoration(
            border: isSelected
                ? Border.all(color: EmrC.brand, width: 2)
                : isDue
                    ? Border.all(color: EmrC.missed, width: 1.6)
                    : Border.all(color: const Color(0xFFE0E0E0), width: 0.5),
          ),
          padding: const EdgeInsets.all(6),
          child: LayoutBuilder(builder: (context, c) {
            // Day row 22 + gap 4; a visit row 16; the "+N more" line 16.
            const rowHeight = 16.0, moreHeight = 16.0;
            final space = c.maxHeight - 26;
            final fitsAll = visits.length * rowHeight <= space;
            final shown = fitsAll
                ? visits.length
                : ((space - moreHeight) / rowHeight)
                    .floor()
                    .clamp(0, visits.length);
            // Too short even for "+N more": the count goes by the day number.
            final moreLine = !fitsAll && space >= moreHeight;
            final hidden = visits.length - shown;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const SizedBox(width: 5),
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: isToday
                        ? const BoxDecoration(
                            color: EmrC.brand, shape: BoxShape.circle)
                        : null,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                        color: isToday ? Colors.white : Colors.grey.shade700,
                      ),
                    ),
                  ),
                  if (hidden > 0 && !moreLine) ...[
                    const SizedBox(width: 4),
                    Text('+$hidden',
                        style: emrT(10.5, FontWeight.w700, EmrC.brand)),
                  ],
                  if (isDue)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: EmrC.missed.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('Due',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: emrT(10, FontWeight.w700, EmrC.missed)),
                        ),
                      ),
                    ),
                ]),
                if (shown > 0 || moreLine) const SizedBox(height: 4),
                for (final v in visits.take(shown)) _cellVisit(v),
                if (hidden > 0 && moreLine)
                  SizedBox(
                    height: moreHeight,
                    child: Text('+$hidden more',
                        style: emrT(10.5, FontWeight.w700, EmrC.brand)),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  /// One visit in a month cell: discipline badge, time and status dot.
  Widget _cellVisit(ClinicianCalendarVisitData v) {
    final start = _startOf(v)!;
    final look = emrStatusLook(emrVisitStatus(
        completed: v.isVisitCompleted == true,
        missed: v.isVisitMissed == true));
    return Tooltip(
      message: '${v.discipline} · ${v.patientName}\n'
          '${v.visitTypeName} · ${DateFormat('h:mm a').format(start)} · ${look.label}',
      waitDuration: const Duration(milliseconds: 400),
      child: SizedBox(
        height: 16,
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: emrDisciplineColor(v.disciplineColor),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(v.discipline ?? '',
                style: emrT(10, FontWeight.w700, Colors.white)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              DateFormat('h:mm a').format(start),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: emrT(10.5, FontWeight.w500, EmrC.ink2),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration:
                BoxDecoration(color: look.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 2),
        ]),
      ),
    );
  }

  /// The picked day's visits, as the Calendar tab's Month list.
  Widget _dayList() {
    final visits = _on(_day);
    final isDue = DateUtils.isSameDay(_day, _due);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(left: 10, bottom: 8),
        child: Text(
          '${DateFormat('EEE, MM/dd/yyyy').format(_day)} · '
          '${visits.length} visit${visits.length == 1 ? '' : 's'}',
          style: emrT(13, FontWeight.w700),
        ),
      ),
      if (isDue)
        Container(
          margin: const EdgeInsets.only(left: 10, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: EmrC.missed.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            const Icon(Icons.flag_outlined, size: 16, color: EmrC.missed),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Reassessment due on this day',
                  style: emrT(12, FontWeight.w600, EmrC.missed)),
            ),
          ]),
        ),
      Expanded(
        child: visits.isEmpty
            ? const EmrEmptyState('No appointments on this day',
                icon: Icons.event_busy_outlined)
            : ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(scrollbars: false),
                child: ListView(
                  padding: const EdgeInsets.only(left: 10, bottom: 8),
                  children: [
                    for (final v in visits) EmrMonthListCard(visit: v),
                  ],
                ),
              ),
      ),
    ]);
  }
}
