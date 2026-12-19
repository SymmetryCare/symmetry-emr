import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/insurance_filter_api.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/qa_coordinator_manager/qa_coader_filter_manager.dart';

import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';

import 'doc_filter_panel.dart';
import 'correction_row_urgency.dart';
import 'emr_note_flip.dart';
import 'open_emr_patient.dart';

// Same type scale, colours and row look as the Late / Today's Documentation
// popups (late_documentation_view.dart), so the dashboard popups read alike.
const _ink = Color(0xFF686464);
const _headerFill = Color(0xFFE8F4F8);
const _rule = Color(0xFFE8E8E8);

TextStyle _label(double size,
        {FontWeight weight = FontWeight.w400, Color color = _ink}) =>
    TextStyle(
        fontSize: size,
        height: 1.4,
        fontWeight: weight,
        color: color,
        decoration: TextDecoration.none);

class NeedCorrectionPopup extends StatefulWidget {
  const NeedCorrectionPopup({super.key});

  @override
  State<NeedCorrectionPopup> createState() => _NeedCorrectionPopupState();
}

class _NeedCorrectionPopupState extends State<NeedCorrectionPopup> {

  bool _isLoading = true;
  int? _openingFormId;
  /// The Patients list, looked up once to open a patient from a row.
  Future<List<AssignedPatientData>?>? _patients;
  String? _error;
  List<PhysicianOrderData> _items = [];

  int _page       = 1;
  int _totalPages = 1;
  static const int _limit = 20;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _search = TextEditingController();

  /// Filters from the right-side Filters panel (the same panel as Late /
  /// Today's Documentation). Insurance goes to the API; form is matched here.
  DocFilterSelection _filters = const DocFilterSelection();

  /// Header sort (any column) over the rows loaded so far; null = the
  /// server's order.
  EmrColumnSort? _sort;

  /// Headings and their sort tooltip words, in column order.
  static const _headings = [
    ('Patient Name', EmrSortableHeading.textHints),
    ('Form Name', EmrSortableHeading.textHints),
    ('Form Date', ('oldest first', 'newest first')),
    ('Insurance', EmrSortableHeading.textHints),
  ];

  /// The value a header sort orders [item] by.
  static Comparable<Object?>? _sortKey(PhysicianOrderData item, int column) {
    switch (column) {
      case 0:
        return item.patient.name;
      case 1:
        return item.formType;
      case 2:
        return ClinicTime.parse(item.formDate);
      default:
        return item.patient.primaryInsurance;
    }
  }

  /// Every form and insurance the panel offers, loaded once on first open
  /// (the list itself is paged, so its rows don't hold every option).
  Future<(List<String>, List<String>)>? _filterOptions;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100 &&
        !_isLoading &&
        _page < _totalPages) {
      _fetchData(loadMore: true);
    }
  }

  Future<void> _fetchData({bool loadMore = false}) async {
    if (_isLoading && loadMore) return;

    setState(() {
      _isLoading = true;
      _error     = null;
      if (!loadMore) _page = 1;
    });

    try {
      // ✅ pass the selected insurance filter(s) straight to the API instead
      // of only filtering whatever page happens to already be loaded —
      // otherwise matching records on unfetched pages are silently missed
      final savedInsurances = _filters.insurances;
      final insuranceParam =
      savedInsurances.isNotEmpty ? savedInsurances.join(',') : null;

      final result = await getMyTasksList(
        context,
        tab:             'needs_correction',
        page:            loadMore ? _page + 1 : 1,
        limit:           _limit,
        primaryInsurance: insuranceParam,
      );

      final total = result.total ?? 0;
      if (!mounted) return;

      setState(() {
        if (loadMore) {
          _items.addAll(result.data ?? []);
          _page++;
        } else {
          _items = result.data ?? [];
          _page  = 1;
        }
        _totalPages = (total / _limit).ceil();
        _isLoading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error     = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _onTap({
    required int patientFormId,
    required int chartNo,
    required int patientID,
  }) async {
    if (_openingFormId != null) return;
    setState(() => _openingFormId = patientFormId);

    try {
      if (patientFormId <= 0) {
        throw StateError('Missing patient form ID');
      }
      final result = await getPatientFormByPatientID(
        context,
        patientFormId: patientFormId,
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (result.formId <= 0 ||
          (result.patientFormId > 0 && result.patientFormId != patientFormId) ||
          (result.patientId > 0 &&
              patientID > 0 &&
              result.patientId != patientID)) {
        throw StateError('Unexpected patient form details');
      }

      final form = PatientForm.fromDetails(result, patientFormId: patientFormId);
      final selectedPatientId = result.patientId > 0 ? result.patientId : patientID;
      if (form.subForms.isEmpty &&
          selectedPatientId > 0 &&
          result.chartId > 0 &&
          result.episodeId > 0) {
        final chart = await FormBuilderManager()
            .getInitFormData(
              context,
              patientID: selectedPatientId,
              chartID: result.chartId,
              episodeID: result.episodeId,
            )
            .timeout(const Duration(seconds: 30));
        if (!mounted) return;
        if (chart.isEmpty) {
          throw StateError('Could not load the patient chart forms');
        }
        form.subForms = form.sectionsFromChart([
          if (chart['filled'] case final List<PatientForm> filled) ...filled,
          if (chart['unfilled'] case final List<PatientForm> unfilled) ...unfilled,
        ], patientFormId: patientFormId);
      }
      if (form.subForms.isEmpty) {
        await _showFormError('This form has no sections to show.');
        return;
      }

      final role = await TokenManager.getRole();
      if (!mounted) return;
      final referral = result.referralData;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OasisFormMapper(
            form: form,
            subForm: form.subForms.first,
            patient: ChartPatientReferral(
              patientId: selectedPatientId,
              firstName: referral.patientFirstname,
              lastName: referral.patientLastname,
              contactNumber: referral.patientPhone,
              address: referral.patientAddress,
              imageUrl: referral.patientImageUrl,
              gender: Gender(genderID: 1, genderName: 'Male'),
              dateOfBirth: DateTime.tryParse(referral.patientDob) ?? DateTime.now(),
              chartNo: referral.patientChartNo > 0 ? referral.patientChartNo : chartNo,
              episodes: [],
            ),
            userRole: role,
            appBarString: 'EMR - Clinical',
            formStatus: 'needs_correction',
          ),
        ),
      );
      if (mounted) _fetchData();
    } catch (_) {
      if (mounted) {
        await _showFormError('Could not load the selected form. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _openingFormId = null);
    }
  }

  Future<void> _showFormError(String message) => showEmrCardDialog<void>(
        context: context,
        builder: (_) => EMRFailedPopup(
          title: 'Could not open form',
          message: message,
        ),
      );

  // ✅ insurance filtering now happens server-side (see _fetchData) so it's
  // no longer applied here — only formType filtering remains client-side,
  // since the API has no equivalent formType query param
  List<PhysicianOrderData> _applyFilters(List<PhysicianOrderData> items) {
    final terms = _search.text.toLowerCase().split(' ')
      ..removeWhere((t) => t.isEmpty);
    final matches = items.where((item) {
      final formMatch =
          _filters.forms.isEmpty || _filters.forms.contains(item.formType);
      final text = [
        item.patient.name,
        'mrn: ${item.patient.mrn}',
        item.formType,
        item.patient.primaryInsurance ?? '',
      ].join(' ').toLowerCase();
      return formMatch && terms.every(text.contains);
    }).toList();
    final sort = _sort;
    return sort == null
        ? matches
        : sort.apply(matches, (item) => _sortKey(item, sort.column));
  }

  Future<void> _showFilters() async {
    _filterOptions ??= () async {
      List<String> distinct(Iterable<String> values) =>
          {...values.map((v) => v.trim()).where((v) => v.isNotEmpty)}.toList()
            ..sort();
      final results = await Future.wait([
        getFormList(context).then((f) => distinct(f.map((e) => e.formName)),
            onError: (_) => <String>[]),
        getDistinctInsuranceProviders(context).then(
            (i) => distinct(i.map((e) => e.providerName)),
            onError: (_) => <String>[]),
      ]);
      return (results[0], results[1]);
    }();
    final (forms, insurances) = await _filterOptions!;
    if (!mounted) return;
    await showDocFilterPanel(
      context,
      // Keep loaded rows' values even if the option APIs missed them.
      forms: {...forms, ..._items.map((i) => i.formType)}
          .where((v) => v.isNotEmpty)
          .toList()
        ..sort(),
      insurances: insurances,
      selection: _filters,
      onChanged: (selection) {
        if (!mounted) return;
        final insuranceChanged =
            selection.insurances.length != _filters.insurances.length ||
                !selection.insurances.containsAll(_filters.insurances);
        setState(() => _filters = selection);
        if (insuranceChanged) _fetchData();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Same frame as Today's Documentation (SummaryPopup): margins, padding,
    // search box, filter icon, header row, gutter and scrollbar.
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 20.0, horizontal: emrCardPopupSideMargin(context)),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        title: "Needs Correction",
        body: const [],
        // The list fills the dialog down to its bottom edge.
        expandedBody: Padding(
          padding: const EdgeInsets.fromLTRB(12, 17, 12, 12),
          child: LayoutBuilder(builder: (context, constraints) {
            final scale = math
                .min(constraints.maxWidth / 810, constraints.maxHeight / 555)
                .clamp(.8, 1.35)
                .toDouble();
            final gutter = EmrScrollbar.gutter(scale);
            const searchFontSize = 13.0;
            final searchStyle = _label(searchFontSize);
            final textScaler = MediaQuery.textScalerOf(context);
            // Keep the field height while giving the larger text its full line height.
            final searchPadding = math.max(
              0.0,
              8 * scale -
                  (textScaler.scale(searchFontSize) -
                          textScaler.scale(10 * scale)) *
                      searchStyle.height! /
                      2,
            );
            return Column(
                children: [

                  // ── Search & Filter ─────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                style: searchStyle,
                                decoration: InputDecoration(
                                  hintText: 'Search',
                                  hintStyle: searchStyle,
                                  prefixIcon: Icon(Icons.search,
                                      size: 16 * scale, color: _ink),
                                  prefixIconConstraints:
                                      BoxConstraints(minWidth: 36 * scale),
                                  suffixIcon: _search.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Clear search',
                                          icon: const Icon(Icons.close, size: 16),
                                          onPressed: () =>
                                              setState(_search.clear),
                                        ),
                                  suffixIconConstraints: BoxConstraints.tightFor(
                                      width: 32 * scale, height: 30 * scale),
                                  isDense: true,
                                  filled: true,
                                  fillColor: const Color(0xFFF6F6F6),
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: searchPadding),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: _rule),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12 * scale),
                            IconButton(
                              tooltip: 'Filter needs correction',
                              icon: Icon(Icons.filter_alt, size: 24 * scale),
                              color: _filters.isEmpty
                                  ? _ink
                                  : const Color(0xFF0089B3),
                              onPressed: _showFilters,
                            ),
                          ],
                        ),
                      ),
                      const Spacer(flex: 5),
                    ],
                  ),
                  SizedBox(height: 21 * scale),

                  // ── Table header ────────────────────────────────────
                  Padding(
                    padding: EdgeInsets.only(right: gutter),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 33 * scale),
                      decoration: BoxDecoration(
                        color: _headerFill,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      // Headings at the dashboard's size, as the rows.
                      child: EmrDialogFullText(scale: scale, child: _CorrectionColumns(cells: [
                        for (var i = 0; i < _headings.length; i++)
                          EmrSortableHeading(
                            label: _headings[i].$1,
                            style: _label(10 * scale, weight: FontWeight.w600),
                            ascending: _sort?.on(i),
                            iconSize: 13 * scale,
                            ascendingHint: _headings[i].$2.$1,
                            descendingHint: _headings[i].$2.$2,
                            onTap: () {
                              if (_scrollController.hasClients) {
                                _scrollController.jumpTo(0);
                              }
                              setState(() =>
                                  _sort = EmrColumnSort.next(_sort, i));
                            },
                          ),
                      ])),
                    ),
                  ),
                  SizedBox(height: 18 * scale),

                  // ── List body ───────────────────────────────────────
                  Expanded(
                    child: EmrDialogFullText(scale: scale, child: EmrLoadSwitch(
                      loading: _isLoading && _items.isEmpty,
                      skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 6),
                      builder: (context) => _error != null && _items.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline,
                              color: Colors.red.shade300, size: 36),
                          const SizedBox(height: 8),
                          Text(_error!,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.red)),
                          const SizedBox(height: 8),
                          TextButton(
                              onPressed: _fetchData,
                              child: const Text('Retry')),
                        ],
                      ),
                    )
                        : Builder(
                      builder: (context) {
                        final filtered =
                        _applyFilters(_items);

                        if (filtered.isEmpty) {
                          return const EmrEmptyState(
                            'No needs correction documentation.',
                            icon: Icons.description_outlined,
                          );
                        }

                        // Same scrollbar and right gutter as Late /
                        // Today's Documentation.
                        return EmrScrollbar(
                          controller: _scrollController,
                          scale: scale,
                          child: ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.only(right: gutter),
                          itemCount:
                          filtered.length + (_isLoading ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == filtered.length) {
                              return const EmrPanelShimmer(
                                kind: EmrSkeleton.rows,
                                count: 1,
                                height: 72,
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              );
                            }
                            final item = filtered[index];
                            // The patient cell opens the chart, the rest of
                            // the row the form. No note flip / highlight any
                            // more: a row is red only when its billing
                            // deadline is near (Establishment settings).
                            return EmrDocRow(
                              key: ValueKey(
                                  '${item.patientFormId}-${item.supplyOrderId}'),
                              urgency: correctionRowUrgency(item),
                              onTap: () => _onTap(
                                patientFormId: item.patientFormId,
                                chartNo: item.patient.chartNo,
                                patientID: item.patient.ptId,
                              ),
                              child: _CorrectionRow(
                                item: item,
                                scale: scale,
                                onOpenPatient: () => openEmrPatient(
                                  context,
                                  item.patient.ptId,
                                  patients: _patients ??=
                                      loadAssignedPatientsForOpen(context),
                                ),
                                opening:
                                    _openingFormId == item.patientFormId,
                                onTap: () => _onTap(
                                  patientFormId: item.patientFormId,
                                  chartNo: item.patient.chartNo,
                                  patientID: item.patient.ptId,
                                ),
                              ),
                            );
                          },
                        ),
                        );
                      },
                    ),
                    )),
                  ),
                ],
            );
          }),
        ),
      ),
    );
  }
}

/// The note QA left when sending the form back for correction: the newest
/// status-history note on a move into a correction status, else the newest
/// note at all. Empty when there is none (the row then says "No Note here").
String correctionNote(PhysicianOrderData item) {
  final withNote = item.statusHistory
      .where((h) => (h.note ?? '').trim().isNotEmpty)
      .toList()
    ..sort((a, b) => (DateTime.tryParse(b.changedAt) ?? DateTime(0))
        .compareTo(DateTime.tryParse(a.changedAt) ?? DateTime(0)));
  for (final h in withNote) {
    if (h.toStatus.toLowerCase().contains('correction')) return h.note!.trim();
  }
  return withNote.isEmpty ? '' : withNote.first.note!.trim();
}

// ─── Columns + single row ────────────────────────────────────────────────────
// Header and rows share [_CorrectionColumns], so the columns line up.

class _CorrectionColumns extends StatelessWidget {
  const _CorrectionColumns({required this.cells});
  final List<Widget> cells;
  static const _flex = [30, 26, 22, 22];

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < _flex.length; i++)
            Expanded(flex: _flex[i], child: Center(child: cells[i])),
        ],
      );
}

class _CorrectionRow extends StatelessWidget {
  final PhysicianOrderData item;
  final double scale;
  final bool opening;
  final void Function() onTap;
  final VoidCallback onOpenPatient;
  const _CorrectionRow({
    required this.item,
    required this.scale,
    required this.opening,
    required this.onTap,
    required this.onOpenPatient,
  });

  Widget _text(String text) => Text(
        text.isEmpty ? '—' : text,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
        style: _label(9 * scale, weight: FontWeight.w600),
      );

  @override
  Widget build(BuildContext context) {
    final diagnosis = item.patient.primaryDiagnosis?.dgnName ?? '';
    return Container(
      constraints: BoxConstraints(minHeight: 89 * scale),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _rule))),
      child: _CorrectionColumns(cells: [
        // Patient Name + MRN + Diagnosis — opens the patient's chart.
        EmrPatientLink(
          onTap: onOpenPatient,
          child: Padding(
          padding:
              EdgeInsets.symmetric(horizontal: 17 * scale, vertical: 8 * scale),
          child: Row(
            children: [
              EmrAvatar(
                url: item.patient.ptImgUrl,
                name: item.patient.name,
                radius: 20 * scale,
              ),
              SizedBox(width: 14 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(item.patient.name,
                        style: _label(10 * scale, weight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis),
                    if (item.patient.mrn > 0)
                      Text('MRN: ${item.patient.mrn}',
                          style: _label(9 * scale),
                          overflow: TextOverflow.ellipsis),
                    if (diagnosis.isNotEmpty && diagnosis != '-')
                      Text(diagnosis,
                          style: _label(9 * scale, weight: FontWeight.w300),
                          overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          ),
        ),

        // Form Name — opens the form with its corrections.
        opening
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      onTap: onTap,
                      child: Text(
                        item.formType.isEmpty ? '—' : item.formType,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                        style: _label(9 * scale,
                            weight: FontWeight.w600, color: ColorManager.blueprime),
                      ),
                    ),
                  ),
                  SizedBox(width: 6 * scale),
                  CorrectionsAiIcon(
                    patientFormId: item.patientFormId,
                    size: 15 * scale,
                  ),
                ],
              ),

        _text(usDateFromString(item.formDate)),
        _text(item.patient.primaryInsurance ?? ''),
      ]),
    );
  }
}
