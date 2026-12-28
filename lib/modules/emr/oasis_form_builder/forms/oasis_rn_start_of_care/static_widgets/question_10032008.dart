import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/primary_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_plan.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_setup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_day_visits.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_rules.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/lupa_warning.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/plan_of_care_disciplines.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/discipline_follow_ups.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/discipline_follow_ups_api.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_text.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_question_model.dart';
import 'package:symmetry_emr/modules/emr/clinician_master/clinician_master_api.dart';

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

  /// The form clinician's employee type (RN, PT...), for "Request LVN to
  /// follow"; '' until loaded or outside a saved form.
  String _clinicianCode = '';
  bool _clinicianAsked = false;

  /// Who follows up each discipline in RIS and the assistants who could, by
  /// lead (RN, PT, OT); task list 1.6.
  Map<String, DisciplineFollowUp> _followUps = const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_clinicianAsked) return;
    _clinicianAsked = true;
    final id = FormPatientScope.of(context);
    if (id != null) _loadClinician(id);
  }

  Future<void> _loadClinician(int patientFormId) async {
    try {
      final form = await getPatientFormByPatientID(context,
          patientFormId: patientFormId);
      if (!mounted) return;
      setState(() =>
          _clinicianCode = form.assignedTo.clinician.abbreviation.trim());
      final followUps = await loadDisciplineFollowUps(context, form.patientId);
      if (!mounted) return;
      setState(() => _followUps = followUps);
      for (final group
          in frequencyGroups(widget.questionWrapper.subQuestionWrappers)) {
        _tickWhenAssistantFollows(group);
      }
    } catch (_) {}
  }

  /// RIS's follow-up setup for [group]'s discipline; null when it has none.
  DisciplineFollowUp? _followUpOf(FrequencyGroup group) {
    final lead = frequencySupervisor(frequencyDiscipline(group.discipline));
    return lead == null ? null : _followUps[lead];
  }

  /// An assistant already follows up in RIS: "Request LVN to follow" is
  /// ticked for the clinician (task list 1.6).
  void _tickWhenAssistantFollows(FrequencyGroup group) {
    if (!group.selected || group.requestFollow) return;
    if (followRequestFor(group.discipline, _clinicianCode) == null) return;
    if (_followUpOf(group)?.assistantFollows == true) group.requestFollow = true;
  }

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
        final follow = followRequestFor(group.discipline, _clinicianCode);
        final discipline = DynamicCheckboxElement(
          label: group.discipline,
          value: '',
          selected: group.selected,
          index: 0,
          onTap: (_, __) {
            group.toggleSelected();
            _tickWhenAssistantFollows(group);
          },
        );
        final manage = TextButton(
          onPressed: () =>
              openCalenderPopup(context, widget.questionWrapper, group),
          child: Text(
            'Manage Frequency',
            style: FormBuilderTextStyle.bold10Style
                .copyWith(color: AppColors.primaryAppLightColor),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.questionWrapper.question.id == 470773008)
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth < 340
                    ? Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [discipline, manage],
                      )
                    : Row(
                        children: [
                          Expanded(child: discipline),
                          Expanded(child: manage),
                        ],
                      ),
              )
            else
              Row(
                children: [
                  Expanded(child: Row(children: [discipline])),
                  Expanded(child: manage),
                ],
              ),
            if (frequency.isNotEmpty)
              Text(
                '($frequency)',
                style: FormBuilderTextStyle.normal10style,
              ),
            if (group.selected && follow != null)
              DynamicCheckboxElement(
                label: 'Request $follow to follow',
                value: '',
                selected: group.requestFollow,
                index: 1,
                onTap: (_, __) => group.requestFollow = !group.requestFollow,
              ),
            if (group.selected && follow != null && group.requestFollow)
              _followAssistant(group, follow),
          ],
        );
      },
    );
  }

  /// Under a ticked "Request LVN to follow": who follows up in RIS, or, when
  /// nobody does, an optional pick of the assistant to ask for.
  Widget _followAssistant(FrequencyGroup group, String follow) {
    final setup = _followUpOf(group);
    final followUp = setup?.followUp;
    if (followUp != null && followUp.assistant) {
      return Padding(
        padding: EdgeInsets.only(left: 8.w),
        child: Text(
          '${followUp.name} (${followUp.abbreviation}) follows up, set in RIS',
          style: FormBuilderTextStyle.normal10style,
        ),
      );
    }
    final assistants = setup?.assistants ?? const <FollowUpClinician>[];
    if (assistants.isEmpty) return const SizedBox.shrink();
    final picked = group.followAssistantId;
    return Padding(
      padding: EdgeInsets.only(left: 8.w),
      child: Row(
        children: [
          Text('Ask for: ', style: FormBuilderTextStyle.normal10style),
          Flexible(
            child: DropdownButton<int?>(
              value: assistants.any((a) => a.employeeId == picked)
                  ? picked
                  : null,
              isDense: true,
              isExpanded: true,
              style: FormBuilderTextStyle.normal10style
                  .copyWith(color: Colors.black),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Any $follow (scheduler picks)'),
                ),
                for (final a in assistants)
                  DropdownMenuItem<int?>(
                    value: a.employeeId,
                    child: Text('${a.name} (${a.abbreviation})'),
                  ),
              ],
              onChanged: (id) => group.setFollowAssistant(id,
                  name: assistants
                          .where((a) => a.employeeId == id)
                          .firstOrNull
                          ?.name ??
                      ''),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> openCalenderPopup(BuildContext context,
      QuestionWrapper questionWrapper, FrequencyGroup group) async {
    // The dialog is another route: read the form's patient here.
    final patientFormId = FormPatientScope.of(context);
    await showDialog(
        context: context,
        builder: (context) {
          return CalenderPopup(
              templeteName: widget.templeteName,
              questionWrapper: questionWrapper,
              discipline: group.discipline,
              patientFormId: patientFormId,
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

  /// The form's patient form: its episode, the patient's visits and the
  /// clinician's discipline. Null outside a saved form: the calendar then
  /// starts this month and anyone plots anything.
  final int? patientFormId;

  /// Loads the episode, visits and clinician for [patientFormId]; tests
  /// pass their own.
  final Future<FrequencyCalendarSetup> Function(
      BuildContext context, int patientFormId) loadSetup;

  /// The picked days replace the disciplines' open visits (a Physician
  /// Order's Edit Frequencies) instead of adding to them.
  final bool replacesOpenVisits;
  const CalenderPopup({
    super.key,
    required this.questionWrapper,
    required this.templeteName,
    required this.discipline,
    this.patientFormId,
    this.requireMinVisits = false,
    this.loadSetup = loadFrequencyCalendarSetup,
    this.replacesOpenVisits = false,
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

  /// The patient's episode, visits and the clinician's discipline, once
  /// loaded; [FrequencyCalendarSetup.none] until then.
  FrequencyCalendarSetup _setup = FrequencyCalendarSetup.none;

  @override
  void initState() {
    _openedWith; // before anything is clicked
    days = generate70Days(DateTime.now());
    _selected = _groups.firstWhere((g) => g.discipline == widget.discipline,
        orElse: () => _groups.first);
    super.initState();
    _loadColors();
    _loadSetup();
  }

  Future<void> _loadSetup() async {
    final id = widget.patientFormId;
    if (id == null) return;
    // Who may plot what (plotRule) reads the Clinician Type Master.
    final master = loadClinicianMaster(context);
    final setup = await widget.loadSetup(context, id);
    await master;
    if (!mounted) return;
    setState(() {
      _setup = setup;
      _setupLoaded = true;
      final shown = [...setup.earlierVisits, ...setup.visits];
      _scheduledByDay = disciplinesByDay(shown);
      _scheduledVisitsByDay = visitsByDay(shown);
      if (setup.episodeStart != null) {
        days = [
          for (final d in frequencyCalendarDays(DateTime.now(),
              episodeStart: setup.episodeStart, episodeEnd: setup.episodeEnd))
            Day(date: d),
        ];
      }
    });
  }

  bool _setupLoaded = false;

  /// A recert form's calendar (not a Physician Order's, which borrows its
  /// question): the visits picked are the next episode's.
  late final bool _forNextEpisode = widget.patientFormId != null &&
      !widget.replacesOpenVisits &&
      recertFrequencyQuestions.contains(widget.questionWrapper.question.id);

  /// The next episode is known, so its days can be picked.
  bool get _nextEpisodeKnown =>
      _setup.nextEpisode &&
      _setup.episodeStart != null &&
      _setup.episodeEnd != null;

  /// Whether a visit may be on [day]: on a recert, only in the next episode.
  bool _allowed(DateTime day) =>
      !_forNextEpisode ||
      (_nextEpisodeKnown &&
          dayWithin(day, _setup.episodeStart!, _setup.episodeEnd!));

  /// Days picked outside the next episode, before the calendar opened on it.
  bool get _hasMisplacedPicks =>
      _forNextEpisode &&
      _nextEpisodeKnown &&
      _groups.any((g) => g.visits.any((d) => !_allowed(d)));

  void _removeMisplacedPicks() {
    for (final g in _groups) {
      final kept = g.visits.where(_allowed).toList();
      if (kept.length != g.visits.length) g.visits = kept;
    }
    setState(() => _showMisplacedError = false);
  }

  bool _showMisplacedError = false;

  /// Whether the patient already has a visit of [group]'s discipline.
  bool _ordered(FrequencyGroup group) => _setup.visits
      .followedBy(_setup.earlierVisits)
      .any((v) => v.discipline == group.discipline);

  /// What the form's clinician may plot for [group] (7.4.1-7.4.3).
  PlotRule _rule(FrequencyGroup group) => plotRule(
      _setup.clinicianCode, group.discipline,
      ordered: _ordered(group));

  /// Whether Save / Back must wait for more visits: a frequency needs two,
  /// another discipline's evaluation is one day (task list 1.5).
  bool get _tooFewVisits {
    if (!widget.requireMinVisits) return false;
    final n = _selected.visits.length;
    if (n >= 2 || _rule(_selected) == PlotRule.oneEvaluation) return false;
    return !(n == 1 &&
        frequencyDaysValid(widget.questionWrapper.question.id,
            _selected.discipline, n));
  }

  Map<String, List<DateTime>> _picks() =>
      {for (final g in _groups) g.discipline: List.of(g.visits)};

  /// The days picked when the calendar opened: closing it unchanged asks
  /// nothing about a LUPA.
  late final Map<String, List<DateTime>> _openedWith = _picks();

  bool get _picksChanged => _picks().entries.any((e) => !setEquals(
      e.value.toSet(), (_openedWith[e.key] ?? const <DateTime>[]).toSet()));

  /// The 30-day periods the picked days leave under their LUPA threshold
  /// (task 2.6). None before a day is picked.
  List<LupaRisk> get _lupaRisks {
    if (_setup.lupa == null) return const [];
    final picks = _picks();
    if (!_picksChanged && picks.values.every((days) => days.isEmpty)) {
      return const [];
    }
    final today = ClinicTime.today();
    return lupaRisks(
      _setup.lupa,
      plannedVisitDays(_setup.visits, picks,
          replacesOpen: widget.replacesOpenVisits, today: today),
      today: today,
    );
  }

  /// Save / Back: asks about too few visits, then about a LUPA (which may be
  /// kept), and closes.
  Future<void> _close() async {
    if (_hasMisplacedPicks) {
      setState(() => _showMisplacedError = true);
      return;
    }
    if (_tooFewVisits) {
      setState(() => _showValidationError = true);
      return;
    }
    if (_picksChanged && !await confirmLupa(context, _lupaRisks)) return;
    if (mounted) Navigator.pop(context);
  }

  void _click(FrequencyGroup group, DateTime day) {
    // A day picked before may still be taken off.
    if (!_allowed(day) &&
        !(_nextEpisodeKnown && group.visits.contains(day))) {
      return;
    }
    final rule = _rule(group);
    if (rule == PlotRule.none) return;
    if (rule == PlotRule.frequency) {
      group.toggleVisit(day);
    } else {
      group.visits = plotClick(rule, group.visits, day);
    }
  }

  /// A day's colour when nothing is picked on it: the episode's first 30
  /// days, its second 30, or outside it (all one colour without an episode).
  Color _dayColor(DateTime day) {
    if (_setup.episodeStart == null) return _firstPeriodColor;
    switch (episodePeriod(day, _setup.episodeStart, _setup.episodeEnd)) {
      case 1:
        return _firstPeriodColor;
      case 2:
        return _secondPeriodColor;
      default:
        return _outsideEpisodeColor;
    }
  }

  /// The disciplines on [day]: the patient's visits, and the other
  /// disciplines picked on this form.
  ({List<String> scheduled, List<String> planned}) _visitsOn(DateTime day) {
    final scheduled = _scheduledByDay[DateTime(day.year, day.month, day.day)] ??
        const <String>[];
    return (
      scheduled: scheduled,
      planned: [
        for (final g in _othersOn(day))
          if (!scheduled.contains(g.discipline)) g.discipline,
      ],
    );
  }

  /// The patient's visits by day ([disciplinesByDay]), set with [_setup].
  Map<DateTime, List<String>> _scheduledByDay = const {};

  /// The patient's visits themselves by day, listed in the day like the
  /// Schedule tab ("OT Revisit · Maria Chen"), set with [_setup].
  Map<DateTime, List<PatientDayVisit>> _scheduledVisitsByDay = const {};

  /// The visit's label: "Visit#7" after the patient's 6 visits of this
  /// discipline, "Evaluation" for the one visit of another's.
  String _visitLabel(FrequencyGroup group, DateTime day, List<DateTime> picked) {
    if (_rule(group) == PlotRule.oneEvaluation) return 'Evaluation';
    final n = plannedVisitNumber(day, picked, _setup.visits, group.discipline);
    final supervisor =
        group.supervisorOn(day, episodeStart: _setup.episodeStart);
    return ['Visit#$n', if (supervisor.isNotEmpty) supervisor].join(' · ');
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
              scheduled: _setup.visits,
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
                      onPressed: _close,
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
                  // The LUPA warning goes in the gap above the weekdays, so
                  // the days stay put under the mouse when it comes or goes.
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: 40.h),
                    child: Center(
                      heightFactor: 1,
                      child: ListenableBuilder(
                        listenable: _selected.changes,
                        builder: (_, __) => LupaWarning(_lupaRisks),
                      ),
                    ),
                  ),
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
                              Row(
                                children: [
                                  if (_setup.episodeStart != null)
                                    const _PeriodLegend(),
                                  const Spacer(),
                                  if (selectedDates.isNotEmpty)
                                    Text(
                                      '(${group.frequency})',
                                      style: FormBuilderTextStyle.normal10style,
                                    ),
                                ],
                              ),
                              if (_forNextEpisode)
                                _NextEpisodeNote(
                                  loading: !_setupLoaded,
                                  start: _nextEpisodeKnown
                                      ? _setup.episodeStart
                                      : null,
                                  end: _setup.episodeEnd,
                                  misplaced: _hasMisplacedPicks,
                                  highlight: _showMisplacedError,
                                  onRemove: _removeMisplacedPicks,
                                ),
                              if (plotRuleNote(_rule(group),
                                      _setup.clinicianCode, group.discipline,
                                      ordered: _ordered(group))
                                  .isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      plotRuleNote(_rule(group),
                                          _setup.clinicianCode, group.discipline,
                                          ordered: _ordered(group)),
                                      style: FormBuilderTextStyle.normal10style
                                          .copyWith(color: Colors.orange.shade800),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 6),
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
                                    final onDay = _visitsOn(day.date);
                                    final mobile = Responsive.isMobile(context);
                                    final dayVisits = _scheduledVisitsByDay[
                                            DateUtils.dateOnly(day.date)] ??
                                        const <PatientDayVisit>[];
                                    return FrequencyDayVisitsHover(
                                      day: day.date,
                                      visits: dayVisits,
                                      child: InkWell(
                                      onTap: _allowed(day.date) || isSelected
                                          ? () => _click(group, day.date)
                                          : null,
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
                                            : _dayColor(day.date),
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
                                                            .normal10style
                                                            .copyWith(
                                                                color: _allowed(day.date)
                                                                    ? null
                                                                    : AppColors.greyColor),
                                                  ),
                                                ),
                                                // Wider screens list the
                                                // visits below instead.
                                                _DayVisitTags(
                                                  scheduled: mobile
                                                      ? onDay.scheduled
                                                      : const [],
                                                  planned: onDay.planned,
                                                ),
                                              ],
                                            ),
                                            mobile
                                                ? const Spacer()
                                                : Expanded(
                                                    child: FrequencyDayVisitLines(
                                                        dayVisits),
                                                  ),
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
                                                    _visitLabel(group, day.date,
                                                        selectedDates),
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
                                    ),
                                    );
                                  },
                                  itemCount: days.length,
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
                        'A frequency needs at least two visits. Another discipline\'s evaluation can be one visit.',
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
                                onTap: _close,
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

// The days of the episode (7.3.2): its first 30, its second 30, outside it.
const _firstPeriodColor = Color(0xfff9edff);
const _secondPeriodColor = Color(0xffe8f3ff);
const _outsideEpisodeColor = Color(0xfff4f4f4);

/// Which colour is which 30 days of the episode.
class _PeriodLegend extends StatelessWidget {
  const _PeriodLegend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: AppColors.textFieldBorderColor),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(text, style: FormBuilderTextStyle.normal10style),
          ],
        );
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        item(_firstPeriodColor, 'First 30 days'),
        item(_secondPeriodColor, 'Second 30 days'),
      ],
    );
  }
}

/// On a recert, above the days: which episode they are, or why none can be
/// picked, and the days picked outside it before.
class _NextEpisodeNote extends StatelessWidget {
  const _NextEpisodeNote({
    required this.loading,
    required this.start,
    required this.end,
    required this.misplaced,
    required this.highlight,
    required this.onRemove,
  });

  final bool loading;

  /// Null when the next episode is not known.
  final DateTime? start;
  final DateTime? end;
  final bool misplaced;

  /// Leaving was refused because of the [misplaced] days.
  final bool highlight;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final from = start;
    final to = end;
    final known = from != null && to != null;
    final warning = FormBuilderTextStyle.normal10style.copyWith(
        color: highlight ? Colors.red : Colors.orange.shade800);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (known)
              Text(
                'Next episode: ${usDate(from)} to ${usDate(to)}. '
                'Only these days can be picked.',
                style: FormBuilderTextStyle.normal10style,
              )
            else
              Text(
                loading
                    ? 'Loading the next episode...'
                    : "The patient's next episode could not be loaded. "
                        'Close the calendar and open it again.',
                style: loading ? FormBuilderTextStyle.normal10style : warning,
              ),
            if (known && misplaced)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Some picked visits are outside the next episode. '
                    'Remove them to continue.',
                    style: warning,
                  ),
                  TextButton(
                    onPressed: onRemove,
                    child: Text(
                      'Remove them',
                      style: FormBuilderTextStyle.bold10Style
                          .copyWith(color: AppColors.primaryAppLightColor),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// In a day's corner (7.3.3): the patient's visits that day, by discipline
/// only (no clinician, no time), and the other disciplines picked on this
/// form (outlined). Their meaning on hover.
class _DayVisitTags extends StatelessWidget {
  const _DayVisitTags({required this.scheduled, required this.planned});

  final List<String> scheduled;
  final List<String> planned;

  Widget _tag(String discipline, {required bool filled}) {
    final color = frequencyDisciplineColor(discipline);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.18) : Colors.white,
        border: Border.all(color: color.withValues(alpha: filled ? 0.5 : 0.9)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        discipline,
        style: FormBuilderTextStyle.bold10Style
            .copyWith(fontSize: 9, color: readableOnPale(color)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (scheduled.isEmpty && planned.isEmpty) return const SizedBox.shrink();
    return Expanded(
      flex: 3,
      child: Align(
        alignment: Alignment.centerRight,
        child: Tooltip(
          message: [
            if (scheduled.isNotEmpty) 'Scheduled: ${scheduled.join(', ')}',
            if (planned.isNotEmpty) 'Picked on this form: ${planned.join(', ')}',
          ].join('\n'),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: [
                for (final d in scheduled) _tag(d, filled: true),
                for (final d in planned) _tag(d, filled: false),
              ],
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

/// Every discipline's tag with its frequency ("2W4, 1W4"): the patient's
/// visits already scheduled plus the days picked here, updated as days are
/// clicked, whichever discipline is selected. A tap shows that discipline on
/// the calendar.
class _DisciplineFrequencyList extends StatefulWidget {
  const _DisciplineFrequencyList({
    required this.groups,
    required this.scheduled,
    required this.selected,
    required this.onSelect,
  });

  final List<FrequencyGroup> groups;

  /// The patient's visits in the episode; empty until loaded.
  final List<PatientDayVisit> scheduled;
  final FrequencyGroup selected;
  final ValueChanged<FrequencyGroup> onSelect;

  @override
  State<_DisciplineFrequencyList> createState() =>
      _DisciplineFrequencyListState();
}

class _DisciplineFrequencyListState extends State<_DisciplineFrequencyList> {
  /// Those with visits (and the one opened) first. Set when opened and when
  /// the scheduled visits arrive, not as days are clicked, so rows do not
  /// move under the mouse.
  late List<FrequencyGroup> _rows;

  @override
  void initState() {
    super.initState();
    _rows = _ordered();
  }

  @override
  void didUpdateWidget(covariant _DisciplineFrequencyList old) {
    super.didUpdateWidget(old);
    if (!identical(old.scheduled, widget.scheduled)) _rows = _ordered();
  }

  List<FrequencyGroup> _ordered() {
    bool first(FrequencyGroup r) =>
        r == widget.selected ||
        r.frequency.isNotEmpty ||
        widget.scheduled.any((v) => v.discipline == r.discipline);
    return [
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
    final frequency =
        disciplineFrequency(row.discipline, widget.scheduled, row.visits);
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
