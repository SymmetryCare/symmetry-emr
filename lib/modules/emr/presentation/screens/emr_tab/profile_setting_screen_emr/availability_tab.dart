import 'package:flutter/material.dart';
// TODO: verify these import paths match your project structure
import 'package:symmetry_emr/app/resources/value_manager.dart'; // AppPadding
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart'; // AllNoDataAvailable
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/route_plan_manager.dart';

class AvailabilityTab extends StatefulWidget {
  const AvailabilityTab({super.key});

  @override
  State<AvailabilityTab> createState() => _AvailabilityTabState();
}

class _AvailabilityTabState extends State<AvailabilityTab> {
  // ---- Design tokens -------------------------------------------------
  static const Color _panelBg = Color(0xFFF2F2F3);
  static const Color _accentBlue = Color(0xFF3FB6E5);
  static const Color _accentBlueBg = Color(0xFFEAF7FC);
  static const Color _borderGrey = Color(0xFFE2E2E4);
  static const Color _textDark = Color(0xFF23272B);
  static const Color _textMuted = Color(0xFF9AA0A6);
  static const Color _textPlaceholder = Color(0xFFBFC3C7);

  // ---- State -----------------------------------------------------------
  DateTime _focusedMonth = DateTime(2025, 9);
  int _selectedDay = 8;

  // Days (within the visible grid) that have existing availability slots,
  // shown in bold in the calendar.
  final Set<int> _availableDays = {10, 16, 22, 28, 3};

  final Map<int, List<_Slot>> _slotsByDay = {
    8: [_Slot(label: 'Wed', from: '10:30 am', to: '04:00am')],
  };

  // ---- Working hours (Map > Optimize Routes plans inside them) ---------
  WorkHours? _hours;
  bool _hoursLoading = true;
  bool _hoursSaving = false;
  TimeOfDay? _start;
  TimeOfDay? _end;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHours());
  }

  static TimeOfDay? _parseHhmm(String? v) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch((v ?? '').trim());
    if (m == null) return null;
    return TimeOfDay(hour: int.parse(m.group(1)!), minute: int.parse(m.group(2)!));
  }

  static String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static int _mins(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _loadHours() async {
    if (!mounted) return;
    setState(() => _hoursLoading = true);
    final hours = await getWorkHours(context);
    if (!mounted) return;
    setState(() {
      _hours = hours;
      _hoursLoading = false;
      _start = _parseHhmm(hours?.ownStart);
      _end = _parseHhmm(hours?.ownEnd);
    });
  }

  String? get _hoursProblem {
    if ((_start == null) != (_end == null)) return 'Pick both a start and an end time.';
    if (_start != null && _mins(_end!) <= _mins(_start!)) {
      return 'The end time must be after the start time.';
    }
    return null;
  }

  Future<void> _saveHours({bool clear = false}) async {
    if (!clear && _hoursProblem != null) return;
    setState(() => _hoursSaving = true);
    final result = await saveWorkHours(
      context,
      start: clear || _start == null ? null : _hhmm(_start!),
      end: clear || _end == null ? null : _hhmm(_end!),
    );
    if (!mounted) return;
    setState(() => _hoursSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.success
            ? (clear ? 'Office hours will be used' : 'Working hours saved')
            : result.message)));
    if (result.success) _loadHours();
  }

  Future<void> _pickTime(bool start) async {
    final initial = (start ? _start : _end) ??
        _parseHhmm(start ? _hours?.start : _hours?.end) ??
        TimeOfDay(hour: start ? 8 : 17, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    setState(() => start ? _start = picked : _end = picked);
  }

  String _show(String? hhmm) {
    final t = _parseHhmm(hhmm);
    return t == null ? '--' : t.format(context);
  }

  Widget _timeBox(String label, TimeOfDay? value, bool start) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: _textDark)),
          const SizedBox(height: 6),
          InkWell(
            onTap: _hoursSaving ? null : () => _pickTime(start),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: value != null ? _accentBlueBg : Colors.white,
                border: Border.all(color: value != null ? _accentBlue : _borderGrey),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(
                    value?.format(context) ?? 'Office hours',
                    style: TextStyle(
                        fontSize: 13,
                        color: value != null ? _textDark : _textPlaceholder),
                  ),
                ),
                const Icon(Icons.access_time, size: 16, color: _textMuted),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _workingHoursCard() {
    final hours = _hours;
    final source = switch (hours?.source) {
      'profile' => 'your hours',
      'office' => 'office hours',
      _ => 'default hours',
    };
    final problem = _hoursProblem;
    final hasOwn = hours?.ownStart != null || hours?.ownEnd != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _borderGrey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Working Hours',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: _textDark)),
          const SizedBox(height: 4),
          const Text(
            'Optimize Routes (Calendar > Map) plans your visits inside these hours. '
            'Leave them empty to use the office hours.',
            style: TextStyle(fontSize: 12, color: _textMuted),
          ),
          const SizedBox(height: 16),
          if (_hoursLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))),
            )
          else ...[
            Row(children: [
              _timeBox('Start', _start, true),
              const SizedBox(width: 14),
              _timeBox('End', _end, false),
            ]),
            if (problem != null) ...[
              const SizedBox(height: 8),
              Text(problem, style: const TextStyle(fontSize: 12, color: Colors.red)),
            ],
            const SizedBox(height: 12),
            if (hours != null)
              Text(
                'Now used: ${_show(hours.start)} – ${_show(hours.end)} ($source)'
                '${hours.officeStart != null && hours.officeEnd != null ? ' · Office: ${hours.officeStart} – ${hours.officeEnd}' : ''}',
                style: const TextStyle(fontSize: 12, color: _textDark),
              ),
            const SizedBox(height: 16),
            Row(children: [
              ElevatedButton(
                onPressed: _hoursSaving || problem != null || _start == null
                    ? null
                    : () => _saveHours(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _hoursSaving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Save',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              if (hasOwn)
                TextButton(
                  onPressed: _hoursSaving ? null : () => _saveHours(clear: true),
                  child: const Text('Use office hours'),
                ),
            ]),
          ],
        ],
      ),
    );
  }

  static const List<String> _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    });
  }

  /// Builds a 5x6 grid (Mon–Sat) of day numbers to display, mirroring the
  /// layout in the design (Sunday column is hidden).
  List<List<int>> _buildGridWeeks() {
    // Anchor the grid the same way the design shows it: first visible row
    // starts on the Monday on/before the 6th of the month, for a total of
    // 5 rows x 6 columns.
    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 6);
    final weekdayIndex = firstOfMonth.weekday - 1; // Monday = 0
    final gridStart = firstOfMonth.subtract(Duration(days: weekdayIndex));

    final weeks = <List<int>>[];
    for (int week = 0; week < 5; week++) {
      final row = <int>[];
      for (int day = 0; day < 6; day++) {
        final date = gridStart.add(Duration(days: week * 7 + day));
        row.add(date.day);
      }
      weeks.add(row);
    }
    return weeks;
  }

  bool _isCurrentMonthDay(int rowIndex, int colIndex, int dayNumber) {
    // Simple heuristic matching the screenshot: first & last row may spill
    // into adjacent months when the day number resets low near the edges.
    if (rowIndex == 0 && dayNumber > 20) return false;
    if (rowIndex == 4 && dayNumber < 10) return false;
    return true;
  }

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    // ── TEMP: UI hidden — showing development placeholder ──────────────────
    // The original UI is preserved below in `_buildActualUi`, just not
    // called from here. Swap the return back to `_buildActualUi(context)`
    // once the forms builder dependency is ready.
    //
    // FIX: was `Expanded(...)`. This widget is rendered inside an
    // IndexedStack (ProfileDetailScreen's tab content), not a Flex/Row/
    // Column, so Expanded has no valid Flex ancestor to attach its
    // FlexParentData to -> "Incorrect use of ParentDataWidget" crash.
    // SizedBox.expand fills the available space safely under any parent.
    //
    // Working Hours is live: Map > Optimize Routes plans inside them. The
    // availability calendar below still waits for the forms builder.
    return SizedBox.expand(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _workingHoursCard(),
            ),
            const SizedBox(height: 40),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Text(
                  'Availability calendar: dependency on forms builder which is under development!',
                  textAlign: TextAlign.center,
                  style: AllNoDataAvailable.customTextStyle(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Original UI — kept intact, currently unused (see build() above)
  // ---------------------------------------------------------------------
  Widget _buildActualUi(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCalendarPanel(),
                          const SizedBox(width: 24),
                          Expanded(child: _buildDetailsPanel()),
                        ],
                      ),
                    ),
                    const Expanded(child: SizedBox())
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Calendar (left) panel
  // ---------------------------------------------------------------------
  Widget _buildCalendarPanel() {
    final weeks = _buildGridWeeks();

    return Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      decoration: BoxDecoration(
        color: _panelBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: < September - 2025 >
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _navArrow(Icons.chevron_left, () => _changeMonth(-1)),
              Text(
                '${_months[_focusedMonth.month - 1]} - ${_focusedMonth.year}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              _navArrow(Icons.chevron_right, () => _changeMonth(1)),
            ],
          ),
          const SizedBox(height: 28),

          // Weekday labels
          Row(
            children: _weekdayLabels
                .map(
                  (d) => Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            )
                .toList(),
          ),
          const SizedBox(height: 18),

          // Weeks
          for (int r = 0; r < weeks.length; r++) ...[
            Row(
              children: [
                for (int c = 0; c < weeks[r].length; c++)
                  Expanded(child: _buildDayCell(r, c, weeks[r][c])),
              ],
            ),
            if (r != weeks.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _navArrow(IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 20, color: _textDark),
      ),
    );
  }

  Widget _buildDayCell(int rowIndex, int colIndex, int day) {
    final isSelected = day == _selectedDay && colIndex == 2; // "Wed" column
    final isCurrentMonth = _isCurrentMonthDay(rowIndex, colIndex, day);
    final isBold = _availableDays.contains(day);

    final textColor = !isCurrentMonth
        ? _textPlaceholder
        : (isSelected ? _textDark : _textDark);

    return Center(
      child: GestureDetector(
        onTap: () => setState(() => _selectedDay = day),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: isSelected
              ? BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          )
              : null,
          child: Text(
            day.toString().padLeft(2, '0'),
            style: TextStyle(
              fontSize: 14,
              color: textColor,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Details (right) panel
  // ---------------------------------------------------------------------
  Widget _buildDetailsPanel() {
    final slots = _slotsByDay[_selectedDay] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // From / To row
        const Row(
          children: [
            Expanded(
              child: _TimeField(
                label: 'From',
                value: '10:30 am',
                isFilled: true,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _TimeField(
                label: 'To',
                value: '00:00',
                isFilled: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Existing slots
        for (int i = 0; i < slots.length; i++) ...[
          _buildSlotCard(slots[i]),
          const SizedBox(height: 12),
        ],

        const Spacer(),

        // Add New button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentBlue,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              '+ Add New',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotCard(_Slot slot) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _borderGrey),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                slot.label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              Text(
                '${slot.from} to ${slot.to}',
                style: const TextStyle(
                  fontSize: 13,
                  color: _textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _ActionButton(icon: Icons.edit_outlined, label: 'Edit', onTap: () {}),
            const SizedBox(width: 10),
            _ActionButton(
              icon: Icons.delete_outline,
              label: 'Delete',
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Reusable pieces
// ---------------------------------------------------------------------

class _Slot {
  final String label;
  final String from;
  final String to;

  _Slot({required this.label, required this.from, required this.to});
}

class _TimeField extends StatelessWidget {
  final String label;
  final String value;
  final bool isFilled;

  const _TimeField({
    required this.label,
    required this.value,
    required this.isFilled,
  });

  static const Color _accentBlue = Color(0xFF3FB6E5);
  static const Color _accentBlueBg = Color(0xFFEAF7FC);
  static const Color _borderGrey = Color(0xFFE2E2E4);
  static const Color _textDark = Color(0xFF23272B);
  static const Color _textPlaceholder = Color(0xFFBFC3C7);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isFilled ? _accentBlueBg : Colors.white,
        border: Border.all(color: isFilled ? _accentBlue : _borderGrey),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time, size: 18, color: _textDark),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(width: 8),
          const Text('|', style: TextStyle(color: _borderGrey, fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                color: isFilled ? _textDark : _textPlaceholder,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  static const Color _borderGrey = Color(0xFFE2E2E4);
  static const Color _textDark = Color(0xFF23272B);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            border: Border.all(color: _borderGrey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: _textDark),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}