import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Colours from the ProHealth "Edit Frequencies" design.
// ─────────────────────────────────────────────────────────────────────────────
const _kText = Color(0xFF3F3F3F);
const _kSoft = Color(0xFF6F6C6C);
const _kMuted = Color(0xFFBDBDBD);
const _kVisitDay = Color(0xFFDAEFF5); // a visit of the chosen discipline
const _kFirstWeek = Color(0xFFE3F1E4); // first week of the frequency
const _kInFrequency = Color(0xFFFFF1F0); // rest of the frequency
const _kAfterDc = Color(0xFFFFEFD8); // after the discipline's discharge
const _kBlue = Color(0xFF0080B2);
const _kCheck = Color(0xFF33974A);

/// Each discipline's colour for its visit labels.
const _kDisciplineColor = {
  'PT': _kBlue,
  'OT': Color(0xFFF39C3C),
  'ST': Color(0xFF5B7DB1),
  'PTA': Color(0xFFF0569A),
};

// ─────────────────────────────────────────────────────────────────────────────
// DATA
// ─────────────────────────────────────────────────────────────────────────────

/// One label in a day cell. [discipline] null = an episode marker
/// ("Episode Starts", "Start of 2nd 30 days").
class _CalEvent {
  final DateTime date;
  final String label;
  final String? discipline;
  final bool completed;
  const _CalEvent(this.date, this.label, {this.discipline, this.completed = false});

  bool get isMarker => discipline == null;
}

/// A discipline's frequency: the order text, when it starts, and its
/// discharge date (null = runs to the end of the episode).
class _Frequency {
  final String order;
  final DateTime effective;
  final DateTime? discharge;
  const _Frequency(this.order, this.effective, this.discharge);
}

// TODO(backend): load the episode, frequencies and visits for the patient.
final _kEpisodeStart = DateTime(2025, 4, 2);
final _kEpisodeEnd = DateTime(2025, 5, 31);
final _kSampleToday = DateTime(2025, 4, 10);

final _kFrequencies = <String, _Frequency>{
  'PT': _Frequency('2w2, 1w3 eff 4/2/2025', DateTime(2025, 4, 2), DateTime(2025, 4, 30)),
  'OT': _Frequency('1w2, 2w1 eff 4/4/2025', DateTime(2025, 4, 4), DateTime(2025, 5, 1)),
  'PTA': _Frequency('3w1 eff 4/9/2025', DateTime(2025, 4, 9), DateTime(2025, 4, 30)),
  'ST': _Frequency('2w2 eff 4/15/2025', DateTime(2025, 4, 15), null),
};

final _kEvents = <_CalEvent>[
  _CalEvent(DateTime(2025, 4, 2), 'Episode Starts'),
  _CalEvent(DateTime(2025, 4, 2), 'PT SOC', discipline: 'PT', completed: true),
  _CalEvent(DateTime(2025, 4, 4), 'OT Eval', discipline: 'OT', completed: true),
  _CalEvent(DateTime(2025, 4, 5), 'PT Revisit', discipline: 'PT', completed: true),
  _CalEvent(DateTime(2025, 4, 8), 'PT Revisit', discipline: 'PT', completed: true),
  _CalEvent(DateTime(2025, 4, 10), 'PT Revisit', discipline: 'PT'),
  _CalEvent(DateTime(2025, 4, 10), 'OT Revisit', discipline: 'OT'),
  _CalEvent(DateTime(2025, 4, 11), 'PTA Missed Visit', discipline: 'PTA'),
  _CalEvent(DateTime(2025, 4, 15), 'ST Eval', discipline: 'ST'),
  _CalEvent(DateTime(2025, 4, 17), 'OT Revisit', discipline: 'OT'),
  _CalEvent(DateTime(2025, 4, 19), 'PT Revisit', discipline: 'PT'),
  _CalEvent(DateTime(2025, 4, 24), 'OT Revisit', discipline: 'OT'),
  _CalEvent(DateTime(2025, 4, 24), 'PT Revisit', discipline: 'PT'),
  _CalEvent(DateTime(2025, 4, 24), 'ST Revisit', discipline: 'ST'),
  _CalEvent(DateTime(2025, 4, 30), 'PT Discipline DC', discipline: 'PT'),
  _CalEvent(DateTime(2025, 5, 1), 'OT Discipline DC', discipline: 'OT'),
  _CalEvent(DateTime(2025, 5, 2), 'ST Revisit', discipline: 'ST'),
  _CalEvent(DateTime(2025, 5, 3), 'Start of 2nd 30 days'),
];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ─────────────────────────────────────────────────────────────────────────────
// FREQUENCY DETAIL SCREEN
// ─────────────────────────────────────────────────────────────────────────────

/// Plan of Care → Frequencies "+" → Edit Frequencies. A continuous calendar of
/// the episode, coloured by the chosen discipline's frequency periods.
class FrequencyDetailScreen extends StatefulWidget {
  const FrequencyDetailScreen({super.key});

  @override
  State<FrequencyDetailScreen> createState() => _FrequencyDetailScreenState();
}

class _FrequencyDetailScreenState extends State<FrequencyDetailScreen> {
  String _discipline = 'PT';
  static const _disciplines = ['ALL', 'PT', 'OT', 'PTA', 'ST'];

  @override
  Widget build(BuildContext context) {
    final nav = context.read<EMRNavigationController>();

    return Container(
      height: double.infinity,
      color: Colors.white,
      child: LayoutBuilder(builder: (context, c) {
        final hPad = c.maxWidth >= 1100
            ? 118.0
            : (c.maxWidth >= 700 ? 40.0 : AppPadding.p16);
        final freq = _kFrequencies[_discipline];

        final discipline = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Discipline',
                style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
            const SizedBox(height: AppSize.s6),
            _DisciplineDropdown(
              value: _discipline,
              items: _disciplines,
              onChanged: (v) => setState(() => _discipline = v),
            ),
            const SizedBox(height: AppSize.s8),
            Text(
                freq == null
                    ? 'All disciplines'
                    : frequencyWithDiscipline(_discipline, freq.order),
                style: const TextStyle(
                    fontSize: FontSize.s12,
                    fontStyle: FontStyle.italic,
                    color: _kSoft)),
          ],
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top bar ────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(AppPadding.p10, AppPadding.p10, hPad, 0),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: AppSize.s12,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: nav.closeFrequencyDetail,
                        icon: const Icon(Icons.arrow_back, size: 20, color: _kText),
                      ),
                      SizedBox(width: hPad > 60 ? hPad - 70 : AppSize.s6),
                      Text(nav.isAddingFrequency ? 'Add Frequency' : 'Edit Frequencies',
                          style: const TextStyle(
                              fontSize: FontSize.s12,
                              fontWeight: FontWeight.w600,
                              color: _kText)),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppPadding.p6),
                    child: discipline,
                  ),
                ],
              ),
            ),

            // ── Calendar + buttons ─────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(hPad, AppPadding.p24, hPad, 34),
                child: Column(
                  children: [
                    LayoutBuilder(builder: (context, cc) {
                      const minWidth = 640.0;
                      final cal = _EpisodeCalendar(
                        discipline: _discipline,
                        frequency: freq,
                      );
                      if (cc.maxWidth >= minWidth) return cal;
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(width: minWidth, child: cal),
                      );
                    }),
                    const SizedBox(height: AppSize.s24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomButtonTransparent(
                          text: 'Cancel',
                          onPressed: nav.closeFrequencyDetail,
                        ),
                        const SizedBox(width: AppSize.s12),
                        CustomElevatedButton(
                          text: 'Save',
                          width: 100,
                          // TODO(backend): save the frequency once an endpoint exists.
                          onPressed: nav.closeFrequencyDetail,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DISCIPLINE DROPDOWN
// ─────────────────────────────────────────────────────────────────────────────

class _DisciplineDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _DisciplineDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 183,
      height: 24,
      padding: const EdgeInsets.only(left: AppPadding.p30, right: AppPadding.p8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFF9E9E9E)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          isDense: true,
          icon: const Icon(Icons.arrow_drop_down, size: 20, color: Colors.black87),
          style: const TextStyle(fontSize: FontSize.s12, color: _kText),
          items: [
            for (final d in items) DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EPISODE CALENDAR — one continuous 7-column grid from the Sunday before the
// episode start to the Saturday after its end.
// ─────────────────────────────────────────────────────────────────────────────

class _EpisodeCalendar extends StatelessWidget {
  final String discipline;
  final _Frequency? frequency; // null for ALL

  const _EpisodeCalendar({required this.discipline, required this.frequency});

  static const _months = [
    '', 'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  Color? _background(DateTime day, List<_CalEvent> events) {
    if (day.isBefore(_kEpisodeStart) || day.isAfter(_kEpisodeEnd)) return null;
    final visits = events.where((e) => !e.isMarker);
    final mine = discipline == 'ALL'
        ? visits.isNotEmpty
        : visits.any((e) => e.discipline == discipline);
    if (mine) return _kVisitDay;
    final f = frequency;
    if (f == null) return _kInFrequency;
    if (day.isBefore(f.effective)) return _kAfterDc;
    if (day.isBefore(f.effective.add(const Duration(days: 7)))) return _kFirstWeek;
    if (f.discharge == null || !day.isAfter(f.discharge!)) return _kInFrequency;
    return _kAfterDc;
  }

  @override
  Widget build(BuildContext context) {
    final first = _kEpisodeStart.subtract(Duration(days: _kEpisodeStart.weekday % 7));
    final last = _kEpisodeEnd.add(Duration(days: 6 - _kEpisodeEnd.weekday % 7));
    final days = <DateTime>[
      for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) d,
    ];

    const headers = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      children: [
        Row(
          children: [
            for (final h in headers)
              Expanded(
                child: Center(
                  child: Text(h,
                      style: const TextStyle(
                          fontSize: FontSize.s12, color: _kSoft)),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSize.s14),
        for (int w = 0; w < days.length ~/ 7; w++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (int i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(child: _cell(days[w * 7 + i])),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(DateTime day) {
    final events = _kEvents.where((e) => _sameDay(e.date, day)).toList();
    final bg = _background(day, events);
    final inEpisode = bg != null;
    final markers = events.where((e) => e.isMarker).toList();
    final visits = events.where((e) => !e.isMarker).toList();
    final shown = visits.take(2).toList();
    final more = visits.length - shown.length;
    final isToday = _sameDay(day, _kSampleToday);
    final dayText = day.day == 1 ? '${_months[day.month]} 1' : '${day.day}';

    // The first marker sits beside the day number when it is short
    // ("Episode Starts"), otherwise under it.
    final besideNumber = markers.isNotEmpty ? markers.first : null;

    return Container(
      height: 76,
      color: bg ?? Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  isToday
                      ? Container(
                          width: 20,
                          height: 20,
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
                              fontSize: FontSize.s12,
                              color: inEpisode ? _kText : _kMuted)),
                  if (besideNumber != null) ...[
                    const SizedBox(width: AppSize.s6),
                    Flexible(
                      child: Text(besideNumber.label,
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
              const SizedBox(height: AppSize.s8),
              for (final e in shown) _VisitLabel(event: e),
            ],
          ),
          if (more > 0)
            const Positioned(
              right: 0,
              bottom: 0,
              child: Text('More',
                  style: TextStyle(fontSize: FontSize.s10, color: _kBlue)),
            ),
        ],
      ),
    );
  }
}

class _VisitLabel extends StatelessWidget {
  final _CalEvent event;
  const _VisitLabel({required this.event});

  @override
  Widget build(BuildContext context) {
    final color = _kDisciplineColor[event.discipline] ?? _kSoft;
    final bold = event.discipline == 'PT';
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Row(
        children: [
          Flexible(
            child: Text(event.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: FontSize.s10,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: color)),
          ),
          if (event.completed) ...[
            const SizedBox(width: AppSize.s6),
            const Icon(Icons.check, size: 10, color: _kCheck),
          ],
        ],
      ),
    );
  }
}
