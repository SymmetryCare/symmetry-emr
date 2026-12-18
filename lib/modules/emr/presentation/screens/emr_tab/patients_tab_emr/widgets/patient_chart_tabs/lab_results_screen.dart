import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_chart_records.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_records_common.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';

/// The patient's lab results: panel filter, flagged values, RIS pagination.
class LabResultsScreen extends StatefulWidget {
  final int patientId;
  final int chartId;
  final int episodeId;

  const LabResultsScreen({
    super.key,
    required this.patientId,
    required this.chartId,
    required this.episodeId,
  });

  @override
  State<LabResultsScreen> createState() => _LabResultsScreenState();
}

class _LabResultsScreenState extends State<LabResultsScreen> {
  static const _allPanels = 'All';
  static const _pageSizes = [10, 20, 50, 100];

  List<LabResultItem>? _items;
  bool _loading = true;
  String _panel = _allPanels;
  ChartDateFilter? _date;
  int _page = 1;
  int _perPage = 10;

  String get _key => 'chart:lab:${widget.patientId}:${widget.chartId}:${widget.episodeId}';

  @override
  void initState() {
    super.initState();
    final cached = EmrDataCache.peek<List<LabResultItem>>(_key);
    if (cached != null) {
      _items = cached;
      _loading = false;
    }
    if (cached == null || EmrDataCache.needsRefresh(_key)) {
      // Quiet when something is already on screen; the skeleton is for the
      // very first load only.
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load({bool retry = false}) async {
    if (retry) setState(() => _loading = true);
    final page = await getLabResults(
      context: context,
      patientId: widget.patientId,
      chartId: widget.chartId,
      episodeId: widget.episodeId,
    );
    if (!mounted) return;
    if (page != null) EmrDataCache.put(_key, page.items);
    setState(() {
      if (page != null) _items = page.items;
      _loading = false;
    });
  }

  List<String> get _panels {
    final seen = <String>[];
    for (final i in _items ?? const <LabResultItem>[]) {
      final p = i.panel;
      if (p != null && !seen.contains(p)) seen.add(p);
    }
    return seen;
  }

  /// The day the lab work was done: Collected, else Reported.
  static DateTime? _labDay(LabResultItem i) {
    final d = i.collectedAt ?? i.reportedAt;
    return d == null ? null : DateUtils.dateOnly(d);
  }

  /// Every day with lab work, newest first (one chip each).
  List<DateTime> get _days {
    final days = <DateTime>{};
    for (final i in _items ?? const <LabResultItem>[]) {
      final d = _labDay(i);
      if (d != null) days.add(d);
    }
    return days.toList()..sort((a, b) => b.compareTo(a));
  }

  /// Rows inside the date filter (by Collected, else Reported date).
  Iterable<LabResultItem> get _inDate => (_items ?? const <LabResultItem>[])
      .where((i) => _date == null || _date!.contains(i.collectedAt ?? i.reportedAt));

  /// Rows in the chosen panel (date chip counts follow the panel).
  Iterable<LabResultItem> get _inPanel =>
      (_items ?? const <LabResultItem>[]).where((i) => _panel == _allPanels || i.panel == _panel);

  /// Date chip counts follow the panel filter.
  int _countOnDay(DateTime? day) =>
      _inPanel.where((i) => day == null || _labDay(i) == day).length;

  void _setDate(ChartDateFilter? d) => setState(() {
        _date = d;
        _page = 1;
      });

  /// Panel pill counts follow the date filter.
  int _countFor(String panel) => _inDate.where((i) => panel == _allPanels || i.panel == panel).length;

  List<LabResultItem> get _filtered =>
      _inDate.where((i) => _panel == _allPanels || i.panel == _panel).toList();

  @override
  Widget build(BuildContext context) {
    final all = _items;
    return Padding(
      padding: const EdgeInsets.all(AppPadding.p20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lab Results', style: PatientsFormsHeadData.customTextStyle(context)),
          const SizedBox(height: 4),
          Text(all == null ? '' : 'Total Records: ${all.length}', style: PatientsFormsSubData.customTextStyle(context)),
          const SizedBox(height: AppSizeConst.A20),
          if (_loading && all == null)
            const EmrTableShimmer(rows: 6, columns: 6, header: true)
          else if (all == null)
            ChartErrorState(what: 'lab results', onRetry: () => _load(retry: true))
          else if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmrEmptyState('No lab results yet', icon: Icons.science_outlined),
            )
          else
            _content(),
        ],
      ),
    );
  }

  Widget _content() {
    final rows = _filtered;
    final totalPages = (rows.length / _perPage).ceil().clamp(1, 1 << 30);
    final page = _page > totalPages ? totalPages : _page;
    final shown = rows.skip((page - 1) * _perPage).take(_perPage).toList();
    final panels = _panels;
    final days = _days;
    // A day picked from the chips shows on its chip, not on the range pill.
    final dayPicked = _date != null && days.any(_date!.isDay);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Date of lab work: one click per day, above the test chips.
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        ChartCountPill(
          label: 'All dates',
          count: _countOnDay(null),
          selected: _date == null,
          onTap: () => _setDate(null),
        ),
        for (final d in days)
          ChartCountPill(
            label: usDateText(d),
            count: _countOnDay(d),
            selected: _date?.isDay(d) ?? false,
            onTap: () => _setDate(ChartDateFilter.day(d)),
          ),
        ChartDateFilterChip(
          value: dayPicked ? null : _date,
          onChanged: _setDate,
        ),
      ]),
      if (panels.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final p in [_allPanels, ...panels])
            ChartCountPill(
              label: p,
              count: _countFor(p),
              selected: _panel == p,
              onTap: () => setState(() {
                _panel = p;
                _page = 1;
              }),
            ),
        ]),
      ],
      const SizedBox(height: 14),
      EmrTableBar(
        child: Row(children: [
          Expanded(flex: 3, child: Text('Test', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Result', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Reference', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Flag', style: EmrTableBar.titleStyle)),
          Expanded(flex: 3, child: Text('Collected', style: EmrTableBar.titleStyle)),
          Expanded(flex: 3, child: Text('Reported', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Ordered by', style: EmrTableBar.titleStyle)),
          const SizedBox(width: 44),
        ]),
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: EmrEmptyState(
              _date != null ? 'No results on this date' : 'No results in this panel',
              icon: Icons.science_outlined),
        )
      else
        for (final r in shown) LabRow(item: r),
      const SizedBox(height: 10),
      PaginationControlsWidget(
        alwaysShow: true,
        currentPage: page,
        items: rows,
        totalItems: rows.length,
        itemsPerPage: _perPage,
        pageSizeOptions: _pageSizes,
        onItemsPerPageChanged: (n) => setState(() {
          _perPage = n;
          _page = 1;
        }),
        onPreviousPagePressed: () => setState(() => _page = page > 1 ? page - 1 : 1),
        onPageNumberPressed: (p) => setState(() => _page = p),
        onNextPagePressed: () => setState(() => _page = page < totalPages ? page + 1 : page),
      ),
    ]);
  }
}

/// Colour of a flag: red high, amber low, green normal.
Color? labFlagColor(String? flag) => switch (flag) {
      'high' => EmrC.missed,
      'low' => EmrC.onTheWay,
      'normal' => EmrC.completed,
      _ => null,
    };

String labFlagLabel(String flag) => switch (flag) {
      'high' => 'High',
      'low' => 'Low',
      'normal' => 'Normal',
      _ => flag,
    };

String _when(DateTime? t) => t == null ? kEmptyValue : DateFormat('MMM d, y  h:mm a').format(t);

class LabRow extends StatelessWidget {
  const LabRow({super.key, required this.item});
  final LabResultItem item;

  @override
  Widget build(BuildContext context) {
    final flagColor = labFlagColor(item.flag);
    final abnormal = item.flag == 'high' || item.flag == 'low';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: emrRowCardDecoration(),
      child: Row(children: [
        Expanded(
          flex: 3,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.testName, style: emrT(13, FontWeight.w600), overflow: TextOverflow.ellipsis),
            if (item.panel != null) Text(item.panel!, style: emrT(11, FontWeight.w400, EmrC.ink3)),
          ]),
        ),
        Expanded(
          flex: 2,
          child: Text(
            item.resultText,
            style: emrT(13, abnormal ? FontWeight.w700 : FontWeight.w500, abnormal ? flagColor! : EmrC.ink),
          ),
        ),
        Expanded(flex: 2, child: Text(orEmpty(item.referenceRange), style: emrT(13, FontWeight.w400, EmrC.ink2))),
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.centerLeft,
            child: flagColor == null
                ? Text(kEmptyValue, style: emrT(13, FontWeight.w400, EmrC.ink3))
                : EmrChip(labFlagLabel(item.flag!), flagColor),
          ),
        ),
        Expanded(flex: 3, child: Text(_when(item.collectedAt), style: emrT(12, FontWeight.w400, EmrC.ink2))),
        Expanded(flex: 3, child: Text(_when(item.reportedAt), style: emrT(12, FontWeight.w400, EmrC.ink2))),
        Expanded(
          flex: 2,
          child: Text(orEmpty(item.orderedBy), style: emrT(12, FontWeight.w400, EmrC.ink2), overflow: TextOverflow.ellipsis),
        ),
        SizedBox(
          width: 44,
          child: item.fileUrl == null
              ? null
              : IconButton(
                  tooltip: 'View report',
                  icon: const Icon(Icons.description_outlined, size: 20, color: EmrC.brand),
                  onPressed: () async {
                    final uri = Uri.tryParse(item.fileUrl!);
                    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
        ),
      ]),
    );
  }
}
