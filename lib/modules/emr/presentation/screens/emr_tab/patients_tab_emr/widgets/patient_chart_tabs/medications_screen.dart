import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_chart_records.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_data_cache.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_tablet_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_records_common.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// The patient's medications: Active / Discontinued tabs with counts.
class MedicationsScreen extends StatefulWidget {
  final int patientId;
  final int chartId;
  final int episodeId;

  const MedicationsScreen({
    super.key,
    required this.patientId,
    required this.chartId,
    required this.episodeId,
  });

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  static const _pageSizes = [10, 20, 50, 100];

  List<MedicationRecord>? _items;
  bool _loading = true;
  bool _showActive = true;
  int _page = 1;
  int _perPage = 10;

  String get _key => 'chart:meds:${widget.patientId}:${widget.chartId}:${widget.episodeId}';

  @override
  void initState() {
    super.initState();
    final cached = EmrDataCache.peek<List<MedicationRecord>>(_key);
    if (cached != null) {
      _items = cached;
      _loading = false;
    }
    if (cached == null || EmrDataCache.needsRefresh(_key)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load({bool retry = false}) async {
    if (retry) setState(() => _loading = true);
    final list = await getPatientMedications(
      context: context,
      patientId: widget.patientId,
      chartId: widget.chartId,
      episodeId: widget.episodeId,
    );
    if (!mounted) return;
    if (list != null) EmrDataCache.put(_key, list);
    setState(() {
      if (list != null) _items = list;
      _loading = false;
    });
  }

  int get _activeCount => (_items ?? const <MedicationRecord>[]).where((m) => m.isActive).length;
  int get _discontinuedCount => (_items ?? const <MedicationRecord>[]).where((m) => !m.isActive).length;

  @override
  Widget build(BuildContext context) {
    final all = _items;
    return Padding(
      padding: const EdgeInsets.all(AppPadding.p20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Medications', style: PatientsFormsHeadData.customTextStyle(context)),
          const SizedBox(height: 4),
          Text(all == null ? '' : 'Total Records: ${all.length}', style: PatientsFormsSubData.customTextStyle(context)),
          const SizedBox(height: AppSizeConst.A20),
          if (_loading && all == null)
            const EmrTableShimmer(rows: 6, columns: 6, header: true)
          else if (all == null)
            ChartErrorState(what: 'medications', onRetry: () => _load(retry: true))
          else if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: EmrEmptyState('No medications yet', icon: Icons.medication_outlined),
            )
          else
            _content(all),
        ],
      ),
    );
  }

  Widget _content(List<MedicationRecord> all) {
    final rows = all.where((m) => m.isActive == _showActive).toList();
    final totalPages = (rows.length / _perPage).ceil().clamp(1, 1 << 30);
    final page = _page > totalPages ? totalPages : _page;
    final shown = rows.skip((page - 1) * _perPage).take(_perPage).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        ChartCountPill(
          label: 'Active',
          count: _activeCount,
          selected: _showActive,
          onTap: () => setState(() {
            _showActive = true;
            _page = 1;
          }),
        ),
        ChartCountPill(
          label: 'Discontinued',
          count: _discontinuedCount,
          selected: !_showActive,
          onTap: () => setState(() {
            _showActive = false;
            _page = 1;
          }),
        ),
      ]),
      const SizedBox(height: 14),
      EmrTableBar(
        child: Row(children: [
          Expanded(flex: 4, child: Text('Medication', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Dose', style: EmrTableBar.titleStyle)),
          Expanded(flex: 1, child: Text('Route', style: EmrTableBar.titleStyle)),
          Expanded(flex: 3, child: Text('Frequency', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text('Started', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text(_showActive ? 'Prescriber' : 'Stopped', style: EmrTableBar.titleStyle)),
          Expanded(flex: 2, child: Text(_showActive ? 'Status' : 'Prescriber', style: EmrTableBar.titleStyle)),
          const SizedBox(width: MedicationRow.infoWidth),
        ]),
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: EmrEmptyState(
            _showActive ? 'No active medications' : 'No discontinued medications',
            icon: Icons.medication_outlined,
          ),
        )
      else
        for (final m in shown) MedicationRow(item: m, ptId: widget.patientId),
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

String _day(DateTime? t) => t == null ? kEmptyValue : DateFormat('MMM d, y').format(t);

/// A tap opens the medication's details, view only: medications are changed in
/// the Plan of Care. The "i" opens its information sheet.
class MedicationRow extends StatelessWidget {
  const MedicationRow({super.key, required this.item, required this.ptId});
  final MedicationRecord item;
  final int ptId;

  static const double infoWidth = 40;

  @override
  Widget build(BuildContext context) {
    final grey = !item.isActive;
    Color c(Color active) => grey ? EmrC.ink3 : active;
    final sub = [
      if (item.indication != null) item.indication!,
      if (item.notes != null) item.notes!,
    ].join(' - ');
    final details = item.details;
    final row = Opacity(
      opacity: grey ? .7 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: emrRowCardDecoration().copyWith(color: grey ? EmrC.soft : Colors.white),
        child: Row(children: [
          Expanded(
            flex: 4,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                item.name,
                style: emrT(13, FontWeight.w600, c(EmrC.ink)).copyWith(
                  decoration: grey ? TextDecoration.lineThrough : TextDecoration.none,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (sub.isNotEmpty) Text(sub, style: emrT(11, FontWeight.w400, EmrC.ink3), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
          Expanded(flex: 2, child: Text(orEmpty(item.dose), style: emrT(13, FontWeight.w500, c(EmrC.ink)))),
          Expanded(flex: 1, child: Text(orEmpty(item.route), style: emrT(13, FontWeight.w400, c(EmrC.ink2)))),
          Expanded(flex: 3, child: Text(orEmpty(item.frequency), style: emrT(13, FontWeight.w400, c(EmrC.ink2)))),
          Expanded(flex: 2, child: Text(_day(item.startDate), style: emrT(12, FontWeight.w400, c(EmrC.ink2)))),
          Expanded(
            flex: 2,
            child: Text(
              grey ? _day(item.endDate) : orEmpty(item.prescriber),
              style: emrT(12, FontWeight.w400, c(EmrC.ink2)),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: grey
                ? Text(orEmpty(item.prescriber), style: emrT(12, FontWeight.w400, c(EmrC.ink2)), overflow: TextOverflow.ellipsis)
                : const Align(alignment: Alignment.centerLeft, child: EmrChip('Active', EmrC.completed)),
          ),
          SizedBox(
            width: infoWidth,
            child: Center(child: MedicationInfoButton(medicationId: item.id, name: item.name)),
          ),
        ]),
      ),
    );
    if (details == null) return row;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => MedicationTabletPopup(med: details, ptId: ptId, readOnly: true),
        ),
        child: row,
      ),
    );
  }
}
