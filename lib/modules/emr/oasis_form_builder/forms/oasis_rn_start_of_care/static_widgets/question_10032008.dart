import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/primary_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/plan_of_care_disciplines.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';

class Question10032008 extends StatefulWidget {
  final QuestionWrapper questionWrapper;
  final String templeteName;
  final bool requireMinVisits;
  const Question10032008(
      {super.key,
      required this.questionWrapper,
      required this.templeteName,
      this.requireMinVisits = false});

  @override
  State<Question10032008> createState() => _Question10032008State();
}

class _Question10032008State extends State<Question10032008> {
  bool isLoading = true;

  @override
  void initState() {
    Future.delayed(Duration.zero).then((_) async {
      await loadEmployeeTypes();
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return EmrLoadSwitch(
      loading: isLoading,
      skeleton: const EmrPanelShimmer(
          kind: EmrSkeleton.lines,
          count: 2,
          height: 70,
          padding: EdgeInsets.zero),
      builder: (context) => ChangeNotifierProvider.value(
        value: widget.questionWrapper,
        child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, QuestionWrapper questionWrapper,
              Widget? child) {
            return Column(
              spacing: 10.h,
              children: [
                for (final group
                    in frequencyGroups(questionWrapper.subQuestionWrappers))
                  _getRow(context, group),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _getRow(BuildContext context, FrequencyGroup group) {
    return ListenableBuilder(
      listenable: group.changes,
      builder: (context, _) {
        final frequency = group.frequency;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      DynamicCheckboxElement(
                        label: group.discipline,
                        value: '',
                        selected: group.selected,
                        index: 0,
                        onTap: (_, __) => group.toggleSelected(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => openCalenderPopup(
                        context, widget.questionWrapper, group),
                    child: Text(
                      'Manage Frequency',
                      style: FormBuilderTextStyle.bold10Style
                          .copyWith(color: AppColors.primaryAppLightColor),
                    ),
                  ),
                ),
              ],
            ),
            if (frequency.isNotEmpty)
              Text(
                '($frequency)',
                style: FormBuilderTextStyle.normal10style,
              ),
          ],
        );
      },
    );
  }

  Future<void> openCalenderPopup(BuildContext context,
      QuestionWrapper questionWrapper, FrequencyGroup group) async {
    await showDialog(
        context: context,
        builder: (context) {
          return CalenderPopup(
              templeteName: widget.templeteName,
              questionWrapper: questionWrapper,
              discipline: group.discipline,
              requireMinVisits: widget.requireMinVisits);
        });
  }

  Future<DateTime?> openDatePicker(
      BuildContext context, DateTime? initialDate) async {
    final date = await showDatePicker(
        context: context,
        firstDate: DateTime(1000),
        lastDate: DateTime(4000),
        initialDate: initialDate);
    return date;
  }

  Future<void> loadEmployeeTypes() async {
    if (widget.questionWrapper.isAnswered) {
      isLoading = false;
      if (mounted) {
        setState(() {});
      }
      return;
    }
    setState(() {
      isLoading = true;
    });
    final employeeTypes =
        await FormBuilderManager().getEmployeeTypesByDepartment1(context);
    for (final t in employeeTypes) {
      rememberDisciplineColor(t.abbreviation, t.color);
    }
    widget.questionWrapper.subQuestionWrappers.clear();

    widget.questionWrapper.subQuestionWrappers.addAll(
      employeeTypes.map((element) {
        final index = employeeTypes.indexOf(element);
        final wrapper = SubQuestionWrapper(
          subQuestion: StaticQuestionModel(
              id: index + 1,
              code: null,
              type: AnswerType.static,
              title: '',
              description: '',
              optionsAlignment: OptionsAlignment.vertical,
              scrollAxisAlignment: OptionsAlignment.vertical,
              groupOptions: false,
              options: [
                StaticOptionModel(
                  index: 0,
                  label: element.abbreviation,
                  value: '',
                  selected: false,
                  questionAnswerType: AnswerType.checkbox,
                ),
                StaticOptionModel(
                  index: 1,
                  label: '',
                  value: '',
                  selected: false,
                  questionAnswerType: AnswerType.date,
                ),
              ],
              flags: []),
        );
        wrapper.addListener(widget.questionWrapper.onSubQuestionChanged);
        return wrapper;
      }),
    );

    widget.questionWrapper.forceNotify();

    isLoading = false;
    if (mounted) {
      setState(() {});
    }
  }
}

class CalenderPopup extends StatefulWidget {
  final QuestionWrapper questionWrapper;

  /// The discipline shown first: SN, PT, OT...
  final String discipline;
  final String templeteName;
  final bool requireMinVisits;
  const CalenderPopup({
    super.key,
    required this.questionWrapper,
    required this.templeteName,
    required this.discipline,
    this.requireMinVisits = false,
  });

  @override
  State<CalenderPopup> createState() => _CalenderPopupState();
}

class _CalenderPopupState extends State<CalenderPopup> {
  List<Day> days = [];
  late FrequencyGroup _selected;

  /// The disciplines offered; set once so none goes while days are clicked.
  late final List<FrequencyGroup> _groups =
      frequencyGroups(widget.questionWrapper.subQuestionWrappers);
  bool _showValidationError = false;

  @override
  void initState() {
    days = generate70Days(DateTime.now());
    _selected = _groups.firstWhere((g) => g.discipline == widget.discipline,
        orElse: () => _groups.first);
    super.initState();
    _loadColors();
  }

  /// The server's discipline colours, once (a form already answered does not
  /// load the disciplines). Until then, or if it fails, the fixed ones.
  Future<void> _loadColors() async {
    if (disciplineColorsLoaded) return;
    final types =
        await FormBuilderManager().getEmployeeTypesByDepartment1(context);
    for (final t in types) {
      rememberDisciplineColor(t.abbreviation, t.color);
    }
    if (mounted && types.isNotEmpty) setState(() {});
  }

  /// The other disciplines with a visit picked on [day].
  List<FrequencyGroup> _othersOn(DateTime day) => [
        for (final g in _groups)
          if (g != _selected && g.visits.contains(day)) g,
      ];

  /// Inside a day (not on phones): less on small screens, so the date and
  /// "Visit#" fit.
  double _cellPadding(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1600
          ? 20
          : Responsive.isDesktop(context)
              ? 10
              : 6;

  void _select(FrequencyGroup group) => setState(() => _selected = group);

  /// Left of the calendar (not on phones): the back arrow and, under it, every
  /// discipline with the frequency picked for it.
  Widget _leftSection(BuildContext context, {required Widget back}) {
    return Container(
      width: 80.w.clamp(170.0, 320.0),
      padding: const EdgeInsets.only(right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          back,
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 8),
            child: Text('Disciplines', style: FormBuilderTextStyle.bold10Style),
          ),
          Expanded(
            child: _DisciplineFrequencyList(
              groups: _groups,
              selected: _selected,
              onSelect: _select,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: EdgeInsets.all(Responsive.isMobile(context) ? 10 : 40),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Responsive.isMobile(context)
                ? Container()
                : _leftSection(
                    context,
                    back: IconButton(
                      onPressed: () {
                        if (widget.requireMinVisits) {
                          if (_selected.visits.length < 2) {
                            setState(() {
                              _showValidationError = true;
                            });
                            return;
                          }
                        }
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Responsive.isMobile(context)
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Align(
                              alignment: Alignment.topLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 10.h,
                                children: [
                                  Text(
                                    widget.templeteName,
                                    style: FormBuilderTextStyle.bold14style
                                        .copyWith(fontSize: 16),
                                  ),
                                  Text(
                                    'Plan Of Care',
                                    style: FormBuilderTextStyle.bold10Style,
                                  ),
                                  Text(
                                    'Select Discipline',
                                    style: FormBuilderTextStyle.bold10Style
                                        .copyWith(fontSize: 12),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    child: CustomDropdown<FrequencyGroup>(
                                      items: _groups,
                                      onChanged: (newOption) {
                                        setState(() {
                                          _selected = newOption!;
                                        });
                                      },
                                      initialItem: _selected,
                                      hintText: '(Select)',
                                      listItemBuilder: (context, group, _, __) {
                                        return Html(
                                          data: group.discipline,
                                          style: FormBuilderTextStyle
                                              .htmlTextStyle(false),
                                        );
                                      },
                                      headerBuilder: (context, group, ___) {
                                        return Html(
                                          data: "<b>${group.discipline}</b>",
                                          style: FormBuilderTextStyle
                                              .htmlTextStyle(false),
                                        );
                                      },
                                      decoration: CustomDropdownDecoration(
                                        closedBorder: Border.all(
                                            color:
                                                AppColors.textFieldBorderColor),
                                        closedBorderRadius:
                                            BorderRadius.circular(5),
                                      ),
                                      closedHeaderPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 5, horizontal: 10),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 10.h,
                                children: [
                                  Text(
                                    widget.templeteName,
                                    style: FormBuilderTextStyle.bold14style,
                                  ),
                                  Text(
                                    'Plan Of Care',
                                    style: FormBuilderTextStyle.bold10Style,
                                  )
                                ],
                              ),
                            ),
                            Expanded(
                              child: Align(
                                alignment: Alignment.topRight,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Select Discipline',
                                      style: FormBuilderTextStyle.bold10Style,
                                    ),
                                    Container(
                                      width: 150.w,
                                      child: CustomDropdown<FrequencyGroup>(
                                        items: _groups,
                                        onChanged: (newOption) {
                                          setState(() {
                                            _selected = newOption!;
                                          });
                                        },
                                        initialItem: _selected,
                                        hintText: '(Select)',
                                        listItemBuilder:
                                            (context, group, _, __) {
                                          return Html(
                                            data: group.discipline,
                                            style: FormBuilderTextStyle
                                                .htmlTextStyle(false),
                                          );
                                        },
                                        headerBuilder: (context, group, ___) {
                                          return Html(
                                            data: "<b>${group.discipline}</b>",
                                            style: FormBuilderTextStyle
                                                .htmlTextStyle(false),
                                          );
                                        },
                                        decoration: CustomDropdownDecoration(
                                          closedBorder: Border.all(
                                              color: AppColors
                                                  .textFieldBorderColor),
                                          closedBorderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        closedHeaderPadding:
                                            const EdgeInsets.symmetric(
                                                vertical: 5, horizontal: 10),
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),
                  sbh(40),
                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: Responsive.isMobile(context) ? 5 : 20),
                    child: Row(
                      children: [
                        ...List.generate(7, (index) {
                          final list = [
                            Responsive.isMobile(context) ? "S" : 'Sun',
                            Responsive.isMobile(context) ? "M" : 'Mon',
                            Responsive.isMobile(context) ? "T" : 'Tue',
                            Responsive.isMobile(context) ? "W" : 'Wed',
                            Responsive.isMobile(context) ? "T" : 'Thu',
                            Responsive.isMobile(context) ? "F" : 'Fri',
                            Responsive.isMobile(context) ? "S" : 'Sat',
                          ];
                          return Expanded(
                            child: Center(
                              child: Text(
                                list[index],
                                style: FormBuilderTextStyle.normal10style
                                    .copyWith(color: AppColors.greyColor),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: _selected.changes,
                      builder: (context, _) {
                        final group = _selected;
                        final selectedDates = group.visits;
                        return Container(
                          padding: EdgeInsets.all(
                              Responsive.isMobile(context) ? 5 : 20),
                          child: Column(
                            children: [
                              if (Responsive.isMobile(context))
                                _ColorLegend([
                                  for (final g in _groups)
                                    if (g == group || g.visits.isNotEmpty) g,
                                ]),
                              if (selectedDates.isNotEmpty)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    '(${group.frequency})',
                                    style: FormBuilderTextStyle.normal10style,
                                  ),
                                ),
                              Expanded(
                                child: GridView.builder(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 7,
                                          childAspectRatio:
                                              Responsive.isDesktop(context)
                                                  ? 1.5
                                                  : 1,
                                          crossAxisSpacing:
                                              Responsive.isMobile(context)
                                                  ? 2
                                                  : 10,
                                          mainAxisSpacing:
                                              Responsive.isMobile(context)
                                                  ? 2
                                                  : 10),
                                  itemBuilder: (ctx, index) {
                                    final day = days[index];
                                    bool isSelected =
                                        selectedDates.contains(day.date);
                                    return InkWell(
                                      onTap: () => group.toggleVisit(day.date),
                                      child: Container(
                                        padding: EdgeInsets.all(
                                            Responsive.isMobile(context)
                                                ? 2
                                                : _cellPadding(context)),
                                        color: isSelected
                                            ? Color.alphaBlend(
                                                group.color
                                                    .withValues(alpha: 0.12),
                                                Colors.white)
                                            : const Color(0xfff9edff),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  flex: 2,
                                                  child: Text(
                                                    '${day.date.day == 1 ? DateFormat('MMM').format(day.date) : ''} ${day.date.day.toString()}',
                                                    maxLines: 1,
                                                    style: Responsive.isMobile(
                                                            context)
                                                        ? FormBuilderTextStyle
                                                            .normal10style
                                                            .copyWith(
                                                                fontSize: 8)
                                                        : FormBuilderTextStyle
                                                            .normal10style,
                                                  ),
                                                ),
                                                _OtherVisitDots(
                                                    _othersOn(day.date)),
                                              ],
                                            ),
                                            Responsive.isMobile(context)
                                                ? const Spacer()
                                                : Container(),
                                            if (isSelected)
                                              Padding(
                                                padding: EdgeInsets.only(
                                                    top: Responsive.isMobile(
                                                            context)
                                                        ? 2
                                                        : _cellPadding(
                                                                context) /
                                                            2),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Text(
                                                    [
                                                      'Visit#${selectedDates.indexOf(day.date) + 1}',
                                                      if (group
                                                          .supervisorOn(
                                                              day.date)
                                                          .isNotEmpty)
                                                        group.supervisorOn(
                                                            day.date),
                                                    ].join(' · '),
                                                    style: FormBuilderTextStyle
                                                        .bold10Style
                                                        .copyWith(
                                                      fontSize:
                                                          Responsive.isMobile(
                                                                  context)
                                                              ? 8
                                                              : 12,
                                                      color: group.textColor,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  itemCount: 70,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (_showValidationError)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Please select more than one visit in date calendar',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  Responsive.isMobile(context)
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 20, top: 20),
                          child: Row(
                            spacing: 20,
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              PrimaryButton(
                                onTap: () => Navigator.pop(context),
                                label: 'Close',
                                borderRadius: 10,
                                // width: 120.w,
                                // height: 35.h,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 40, vertical: 10),
                                buttonColor: Colors.white,
                                labelStyle:
                                    FormBuilderTextStyle.normal10style.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              PrimaryButton(
                                onTap: () {
                                  if (widget.requireMinVisits) {
                                    if (_selected.visits.length < 2) {
                                      setState(() {
                                        _showValidationError = true;
                                      });
                                      return;
                                    }
                                  }
                                  Navigator.pop(context);
                                },
                                label: 'Save',
                                borderRadius: 10,
                                // height: 35.h,
                                // width: 120.w,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 40, vertical: 10),
                                labelStyle: FormBuilderTextStyle.normal10style
                                    .copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white),
                              ),
                            ],
                          ),
                        )
                      : Container(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// In a day's corner: a dot per other discipline with a visit picked that day;
/// their names on hover.
class _OtherVisitDots extends StatelessWidget {
  const _OtherVisitDots(this.others);

  final List<FrequencyGroup> others;

  @override
  Widget build(BuildContext context) {
    if (others.isEmpty) return const SizedBox.shrink();
    return Expanded(
      child: Align(
        alignment: Alignment.centerRight,
        child: Tooltip(
          message: others.map((g) => g.discipline).join(', '),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: [for (final g in others) _ColorDot(g.color)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Which colour is which discipline, on phones; elsewhere the list on the
/// left has the tags.
class _ColorLegend extends StatelessWidget {
  const _ColorLegend(this.groups);

  final List<FrequencyGroup> groups;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final g in groups)
                CareTeamTagEMR(g.discipline, color: g.color),
            ],
          ),
        ),
      );
}

/// Every discipline's tag with its picked frequency ("2W4, 1W4"), updated as days
/// are clicked. A tap shows that discipline on the calendar.
class _DisciplineFrequencyList extends StatefulWidget {
  const _DisciplineFrequencyList({
    required this.groups,
    required this.selected,
    required this.onSelect,
  });

  final List<FrequencyGroup> groups;
  final FrequencyGroup selected;
  final ValueChanged<FrequencyGroup> onSelect;

  @override
  State<_DisciplineFrequencyList> createState() =>
      _DisciplineFrequencyListState();
}

class _DisciplineFrequencyListState extends State<_DisciplineFrequencyList> {
  /// Those with visits (and the one opened) first. Set once, so rows do not
  /// move while days are clicked.
  late final List<FrequencyGroup> _rows;

  @override
  void initState() {
    super.initState();
    bool first(FrequencyGroup r) =>
        r == widget.selected || r.frequency.isNotEmpty;
    _rows = [
      ...widget.groups.where(first),
      ...widget.groups.where((r) => !first(r)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([for (final r in _rows) r.changes]),
      builder: (context, _) => ListView.builder(
        itemCount: _rows.length,
        itemBuilder: (context, i) => _row(_rows[i]),
      ),
    );
  }

  Widget _row(FrequencyGroup row) {
    // The tag names the discipline, so the text beside it does not.
    final frequency = frequencySummary(row.visits);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: row == widget.selected
            ? AppColors.skyBlueColor
            : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => widget.onSelect(row),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: CareTeamTagEMR(row.discipline, color: row.color),
                  ),
                ),
                Expanded(
                  child: Text(
                    frequency.isEmpty ? '—' : frequency,
                    style: frequency.isEmpty
                        ? FormBuilderTextStyle.normal10style
                            .copyWith(color: AppColors.grey)
                        : FormBuilderTextStyle.bold10Style,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

List<Day> generate70Days(DateTime currentDate) {
  List<Day> daysList = [];

  // Get first day of current month
  DateTime firstOfCurrentMonth =
      DateTime(currentDate.year, currentDate.month, 1);

  // Step 1: Start from the Sunday before or on the first of the current month
  int daysToSubtract = firstOfCurrentMonth.weekday % 7; // Sunday = 7 % 7 = 0
  DateTime startDate =
      firstOfCurrentMonth.subtract(Duration(days: daysToSubtract));

  // Step 2: Get last day of next month
  DateTime firstOfNextMonth =
      DateTime(currentDate.year, currentDate.month + 1, 1);
  DateTime firstOfNextNextMonth =
      DateTime(currentDate.year, currentDate.month + 2, 1);
  DateTime lastOfNextMonth =
      firstOfNextNextMonth.subtract(const Duration(days: 1));

  // Step 3: Generate all days from startDate until last day of next month
  DateTime datePointer = startDate;
  while (!datePointer.isAfter(lastOfNextMonth)) {
    daysList.add(Day(date: datePointer));
    datePointer = datePointer.add(const Duration(days: 1));
  }

  // Step 4: If less than 70 days, keep adding from month after next
  while (daysList.length < 70) {
    daysList.add(Day(date: datePointer));
    datePointer = datePointer.add(const Duration(days: 1));
  }

  return daysList;
}

class Day {
  DateTime date;

  Day({required this.date});
}
