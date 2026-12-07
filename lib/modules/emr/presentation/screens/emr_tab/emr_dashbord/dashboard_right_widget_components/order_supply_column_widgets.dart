import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/widgets/add_reminder_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/widgets/widgets/edit_checkbox_list_popup.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/emr_dashboard_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/reminder_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_right_widget_components/widgets/order_supply_popup.dart';

/// How many days the To Do list's "Week" view covers: the picked day and
/// the 6 after it (client review 2026-12-04: "what do I have to do
/// tomorrow and the next day…").
const int todoWeekLength = 7;

/// The days the To Do list loads: just [start] for the day view, or
/// [start] and the next 6 days for the week view.
List<DateTime> todoDays(DateTime start, {required bool week}) {
  final first = DateTime(start.year, start.month, start.day);
  if (!week) return [first];
  return List.generate(
    todoWeekLength,
    (i) => DateTime(first.year, first.month, first.day + i),
  );
}

/// Text on the date pill: "12/05/2026", or "12/05 – 12/11/2026" for a week
/// ("12/29/2026 – 01/04/2027" when the week crosses into a new year).
String todoRangeLabel(DateTime start, {required bool week}) {
  final days = todoDays(start, week: week);
  if (!week) return usDate(days.first);
  final first = days.first, last = days.last;
  final from = first.year == last.year
      ? DateFormat('MM/dd').format(first)
      : usDate(first);
  return '$from – ${usDate(last)}';
}

/// Puts a week's reminders in day order; within a day the API's order is
/// kept. Dates are yyyy-MM-dd here, so they sort as text.
List<RemiderListData> sortTodosByDate(List<RemiderListData> items) {
  final indexed = items.asMap().entries.toList()
    ..sort((a, b) {
      final byDate = a.value.date.compareTo(b.value.date);
      return byDate != 0 ? byDate : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}

/// The reminders of the picked priority ('All', 'High', 'Medium', 'Low'),
/// whatever case the priority was saved in.
List<RemiderListData> filterTodosByPriority(
    List<RemiderListData> items, String priority) {
  if (priority.toLowerCase() == 'all') return items;
  final want = priority.trim().toLowerCase();
  return [
    for (final t in items)
      if (t.priority.trim().toLowerCase() == want) t
  ];
}

class DashboardOrderSupplyColumnComponents extends StatefulWidget {
  @override
  State<DashboardOrderSupplyColumnComponents> createState() =>
      _DashboardOrderSupplyColumnComponentsState();
}

class _DashboardOrderSupplyColumnComponentsState
    extends State<DashboardOrderSupplyColumnComponents> with EmrTabShown {

  final GlobalKey _datePillKey = GlobalKey();
  DateTime _selectedDate = DateTime.now();
  String _selectedPriority = 'All';
  /// Day view (one date) or Week view (the picked date + 6 days).
  bool _weekView = false;

  List<RemiderListData> _todos = [];
  bool _isLoading = true;

  @override
  int get tabIndex => 0;

  @override
  void onTabShown() {
    if (EmrDataCache.needsRefresh(_cacheKey)) _loadReminders(quiet: true);
  }

  /// The day's (or week's) reminders of every priority; the Priority filter
  /// is applied on screen, so switching it is instant.
  String get _cacheKey =>
      'dash:todo:${_weekView ? 'week' : 'day'}:${DateFormat('yyyy-MM-dd').format(_selectedDate)}';

  List<RemiderListData> get _shownTodos =>
      filterTodosByPriority(_todos, _selectedPriority);

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  // ── API Call ────────────────────────────────────────────────────────────────
  /// Loads the list for the picked date (or week). What was loaded for it
  /// before is shown at once; the skeleton shows only when nothing is known
  /// yet. [quiet] never shows it (refresh after an edit). The reminder API
  /// takes one date, so the week view asks for each of its 7 days at the
  /// same time and merges them.
  Future<void> _loadReminders({bool quiet = false}) async {
    final key = _cacheKey;
    final cached = EmrDataCache.peek<List<RemiderListData>>(key);
    if (cached != null) {
      setState(() {
        _todos = cached;
        _isLoading = false;
      });
    } else if (!quiet && !_isLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final results = await Future.wait([
        for (final day in todoDays(_selectedDate, week: _weekView))
          getReminderToDoList(
            context: context,
            priority: 'all',
            date: DateFormat('yyyy-MM-dd').format(day),
          ),
      ]);
      final merged = <RemiderListData>[
        for (final r in results) ...r.data,
      ];
      final list = _weekView ? sortTodosByDate(merged) : merged;
      EmrDataCache.put(key, list);
      // The filter may have changed while this was loading.
      if (mounted && key == _cacheKey) setState(() => _todos = list);
    } catch (e) {
      debugPrint("Load reminders error: $e");
    } finally {
      if (mounted && key == _cacheKey) setState(() => _isLoading = false);
    }
  }

  // ── Card Decoration ─────────────────────────────────────────────────────────
  BoxDecoration _cardDecoration() {
    return emrCardDecoration();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          splashColor: Colors.transparent,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: () => showDialog(
            context: context,
            barrierColor: Colors.black.withOpacity(0.2),
            builder: (_) => const OrderSuppliesDialog(),
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: ColorManager.blueprime,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Order Supplies',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppFont.family,
                color: ColorManager.white,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ),
        Expanded(child: _buildToDoListCard(context)),
      ],
    );
  }

  // ── To Do List Card ─────────────────────────────────────────────────────────
  Widget _buildToDoListCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 10, 5, 8),
            child: Row(
              children: [
                Text(
                  'To Do List',
                  style: SearchDropdownConst.customTextStyle(context),
                ),
                const Spacer(),
                InkWell(
                  splashColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: () async {
                    await showDialog(
                      context: context,
                      builder: (context) => AddReminderPopup(),
                    );
                    _loadReminders();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: ColorManager.blueprime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Add reminder',
                        style: emrT(
                          FontSize.s10,
                          FontWeight.w600,
                          ColorManager.blueprime,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Filter Row ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppPadding.p5),
            // Wrap: the column is narrow, so the date controls drop to a
            // second line instead of overflowing when there is no room.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                CustomDropdown(
                  label: 'Priority:',
                  items: const ['All', 'High', 'Medium', 'Low'],
                  initialValue: _selectedPriority,
                  textStyle: const TextStyle(
                    fontSize: FontSize.s11,
                    fontWeight: FontWeight.w500,
                  ),
                  onChanged: (val) {
                    if (val != _selectedPriority) {
                      setState(() => _selectedPriority = val);
                    }
                  },
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TodoRangeToggle(
                      week: _weekView,
                      onChanged: (week) {
                        if (week == _weekView) return;
                        setState(() => _weekView = week);
                        _loadReminders();
                      },
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  key: _datePillKey,
                  onTap: () async {
                    final picked = await CalendarPickerHelper.show(
                      context: context,
                      anchorKey: _datePillKey,
                      selectedDate: _selectedDate,
                    );
                    if (picked != null) {
                      setState(() => _selectedDate = picked);
                      _loadReminders();
                    }
                  },
                  child: Tooltip(
                    message: _weekView
                        ? 'Shows 7 days starting from the picked date'
                        : 'Pick a date',
                    child: _filterBox(
                      todoRangeLabel(_selectedDate, week: _weekView),
                      trailingIcon: Icons.calendar_today_outlined,
                      iconSize: 14,
                    ),
                  ),
                ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Divider(height: 1,
                color: Colors.grey.shade200),
          ),

          // ── Todo List ────────────────────────────────────
          Expanded(
            child: EmrLoadSwitch(
              loading: _isLoading,
              skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 6),
              builder: (_) {
                final todos = _shownTodos;
                if (todos.isEmpty) {
                  final what = _selectedPriority == 'All'
                      ? 'reminders'
                      : '$_selectedPriority priority reminders';
                  return Center(
                    child: Text(
                      _weekView ? 'No $what this week!' : 'No $what found!',
                      style: AllNoDataAvailable.customTextStyle(context),
                    ),
                  );
                }
                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                  itemCount: todos.length,
                  itemBuilder: (_, i) {
                    final card = TodoCard(
                      // Keyed so a card's checkbox state stays with its
                      // reminder when the list changes.
                      key: ValueKey(todos[i].reminderId),
                      item: todos[i],
                      onDeleted: () => _loadReminders(quiet: true),
                      onEdited: () => _loadReminders(quiet: true),
                    );
                    // Week view: a day heading above each day's first task.
                    final newDay = _weekView &&
                        (i == 0 || todos[i].date != todos[i - 1].date);
                    if (!newDay) return card;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TodoDayHeading(date: todos[i].date),
                        card,
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Filter Box ──────────────────────────────────────────────────────────────
  Widget _filterBox(String label,
      {IconData? trailingIcon, double iconSize = 22}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: FontSize.s13,
              fontWeight: FontWeight.w400,
              color: ColorManager.mediumgrey,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 20),
            Icon(trailingIcon, size: iconSize, color: ColorManager.mediumgrey),
          ],
        ],
      ),
    );
  }
}

// ── Day / Week toggle ────────────────────────────────────────────────────────
/// Two-option pill next to the To Do date: "Day" shows the picked date,
/// "Week" shows that date and the 6 days after it.
class TodoRangeToggle extends StatelessWidget {
  final bool week;
  final ValueChanged<bool> onChanged;

  const TodoRangeToggle({super.key, required this.week, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool isWeek) {
      final selected = week == isWeek;
      return InkWell(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        onTap: () => onChanged(isWeek),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? ColorManager.blueprime : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: FontSize.s11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : ColorManager.mediumgrey,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('Day', false), option('Week', true)],
      ),
    );
  }
}

// ── Day heading (week view) ──────────────────────────────────────────────────
/// "Today · Sat, Dec 5" / "Tomorrow · Sun, Dec 6" / "Mon, Dec 7" above each
/// day's tasks in the week view. [date] is the list's yyyy-MM-dd text.
class TodoDayHeading extends StatelessWidget {
  final String date;

  const TodoDayHeading({super.key, required this.date});

  static String label(String date, {DateTime? now}) {
    final d = parseAnyDate(date);
    if (d == null) return date;
    final today = now ?? DateTime.now();
    final t = DateTime(today.year, today.month, today.day);
    final text = DateFormat('EEE, MMM d').format(d);
    final diff = DateTime(d.year, d.month, d.day).difference(t).inDays;
    if (diff == 0) return 'Today · $text';
    if (diff == 1) return 'Tomorrow · $text';
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 6),
      child: Text(
        label(date),
        style: TextStyle(
          fontSize: FontSize.s11,
          fontWeight: FontWeight.w600,
          color: ColorManager.blueprime,
        ),
      ),
    );
  }
}

// ── _TodoCard ─────────────────────────────────────────────────────────────────
// To Do card text colours, from the design (Figma).
const Color _kTodoNameText = Color(0xFF858585);
const Color _kTodoScheduleText = Color(0xFF9E9E9E);
const Color _kTodoDoneText = Color(0xFFBDBDBD);

class TodoCard extends StatefulWidget {
  final RemiderListData item;
  final VoidCallback onDeleted;
  final VoidCallback onEdited;
  final TextStyle? scheduleStyle;

  const TodoCard({
    super.key,
    required this.item,
    required this.onDeleted,
    required this.onEdited,
    this.scheduleStyle,
  });

  @override
  State<TodoCard> createState() => _TodoCardState();
}

class _TodoCardState extends State<TodoCard> {
  late bool _isChecked;

  // Priority → color mapping
  Color get _priorityColor {
    switch (widget.item.priority.toUpperCase()) {
      case 'HIGH':
        return Colors.red;
      case 'MEDIUM':
        return Colors.orange;
      case 'LOW':
        return Colors.green;
      default:
        return ColorManager.blueiconColor;
    }
  }

  @override
  void initState() {
    super.initState();
    _isChecked = widget.item.isCompleted;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Colored Left Bar ─────────────────────────────
          Container(
            width: 4,
            height: 58,
            decoration: BoxDecoration(
              color: _priorityColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                bottomLeft: Radius.circular(8),
              ),
            ),
          ),

          // ── Checkbox ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: ColorManager.blueprime.withOpacity(0.08),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Transform.scale(
                scale: 0.78,
                child: Checkbox(
                  splashRadius: 0,
                  value: _isChecked,
                  onChanged: (val) async{
                    final result = await patchToDoReminder(
                      context: context,
                      reminderId: widget.item.reminderId,
                      title: widget.item.title.trim(),
                      date: widget.item.date,
                      startTime: widget.item.startTime,
                      endTime: widget.item.endTime,
                      priority: widget.item.priority,
                      isCompleted: widget.item.isCompleted  == true ? false : true,
                    );
                    if(result.statusCode == 200 || result.statusCode == 201){
                      setState(() => _isChecked = val ?? false);
                    }else{
                      setState(() => false);
                    }
                  },
                  activeColor: ColorManager.blueprime,
                  checkColor: Colors.white,
                  fillColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return ColorManager.blueprime;
                    }
                    return Colors.transparent;
                  }),
                  side: BorderSide(color: ColorManager.blueprime, width: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ),

          // ── Text Content ──────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.item.title,
                    // Design: Fira Sans Medium 10 px, app text grey.
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: FontSize.s10,
                      height: 1.2,
                      color: _isChecked
                          ? _kTodoDoneText
                          : ColorManager.textPrimaryColor,
                      decoration:
                          _isChecked ? TextDecoration.lineThrough : null,
                      decorationColor: _kTodoDoneText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.item.clinicianName,
                    // Design: Fira Sans Medium 10 px, #858585.
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: FontSize.s10,
                      height: 1.2,
                      color: _isChecked ? _kTodoDoneText : _kTodoNameText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${usDateFromString(widget.item.date)} | ${widget.item.startTime} - ${widget.item.endTime}',
                    // Design: Fira Sans Light 10 px, #9E9E9E.
                    style: const TextStyle(
                      fontWeight: FontWeight.w300,
                      fontSize: FontSize.s10,
                      height: 1.2,
                      color: _kTodoScheduleText,
                    ).merge(widget.scheduleStyle),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          // ── Action Icons ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _isChecked ? const Offstage() :InkWell(
                  onTap: () async {
                    // FIX: compute the future once per tap instead of
                    // inline inside the dialog's builder, which re-fires
                    // the API call on every rebuild of the dialog.
                    final Future<ReminderDataPrefill> reminderPrefillFuture =
                        getReminderToDoPreFill(
                            context: context,
                            reminderId: widget.item.reminderId);
                    await showDialog(
                      context: context,
                      builder: (context) {
                        return FutureBuilder<ReminderDataPrefill>(
                            future: reminderPrefillFuture,
                            builder: (context,snapshot){
                                if(snapshot.connectionState == ConnectionState.waiting){
                                  return const EmrDialogLoading(width: 700, height: 350, kind: EmrSkeleton.lines, count: 5);
                                }
                                if(snapshot.hasError){
                                  return const Center(child: Text("Error loading data"));
                                }
                                return EditCheckboxListPopupRightWidget(preFillData: snapshot.data!,);
                            });

                      },
                    );
                    widget.onEdited();
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                  ),
                ),
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (dialogContext) {
                        var deleting = false;
                        return StatefulBuilder(
                          builder: (dialogContext, setDialogState) => ConfirmPopup(
                            title: 'Delete task?',
                            message: 'This task will be removed from your To Do list.',
                            confirmText: 'Delete',
                            danger: true,
                            loading: deleting,
                            onCancel: () => Navigator.pop(dialogContext),
                            onConfirm: () async {
                              setDialogState(() => deleting = true);
                              String? error;
                              try {
                                final response = await deleteToDoReminder(
                                  context: context,
                                  reminderId: widget.item.reminderId,
                                );
                                if (response.statusCode != 200 && response.statusCode != 201) {
                                  error = response.message;
                                }
                              } catch (e) {
                                error = friendlyApiError(e);
                              }
                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              if (error == null) {
                                widget.onDeleted();
                              } else if (context.mounted) {
                                showDialog(
                                  context: context,
                                  builder: (_) => StatusPopup.error(error!, title: "Couldn't delete task"),
                                );
                              }
                            },
                          ),
                        );
                      },
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}