import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// One chart + episode the clinician can switch the patient chart to,
/// from GET /episodes/patient/:ptId/chart-dropdown.
class ChartEpisodeOption {
  final int chartId;
  final int episodeId;
  final int ptEpisodeId;
  final bool isCurrent;

  /// "Ch #1 Ep #1:04/29/2025-06/27/2025"
  final String label;

  const ChartEpisodeOption({
    required this.chartId,
    required this.episodeId,
    required this.ptEpisodeId,
    required this.isCurrent,
    required this.label,
  });

  factory ChartEpisodeOption.fromData(EpisodeChartDropdownData d) =>
      ChartEpisodeOption(
        chartId: d.chartId,
        episodeId: d.episodeId,
        ptEpisodeId: d.ptEpisodeId,
        isCurrent: d.isCurrent,
        label: d.displayLabel.isNotEmpty
            ? d.displayLabel
            : 'Ch #${d.chartId} Ep #${d.episodeId}',
      );
}

/// "Ch #1 Ep #1:04/29/2025-06/27/2025 ▾" picker shown above the patient
/// header on the patient details screen. Loads the patient's episodes,
/// starts on the current one, and switches the selected patient's
/// chartId / episodeId in EMRNavigationController on change.
class PatientChartEpisodeDropdown extends StatefulWidget {
  final int patientId;

  /// Called after the selection changes (the controller is already updated).
  final ValueChanged<ChartEpisodeOption>? onChanged;

  const PatientChartEpisodeDropdown({
    super.key,
    required this.patientId,
    this.onChanged,
  });

  @override
  State<PatientChartEpisodeDropdown> createState() =>
      _PatientChartEpisodeDropdownState();
}

class _PatientChartEpisodeDropdownState
    extends State<PatientChartEpisodeDropdown> {
  final GlobalKey _boxKey = GlobalKey();
  List<ChartEpisodeOption> _items = const [];
  int _selected = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PatientChartEpisodeDropdown old) {
    super.didUpdateWidget(old);
    if (old.patientId != widget.patientId) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await getEpisodeChartDropdown(context, widget.patientId);
    if (!mounted) return;
    final items = rows.map(ChartEpisodeOption.fromData).toList();
    // Start on the episode the chart is already showing, else the current one.
    final shown = context.read<EMRNavigationController>().selectedPatient;
    var index = items.indexWhere((e) =>
        shown != null &&
        e.chartId == shown.chartId &&
        e.episodeId == shown.episodeId);
    if (index < 0) index = items.indexWhere((e) => e.isCurrent);
    if (index < 0) index = items.isEmpty ? 0 : items.length - 1;
    setState(() {
      _items = items;
      _selected = index;
      _loading = false;
    });
    if (items.isNotEmpty) _apply(items[index]);
  }

  void _apply(ChartEpisodeOption option) {
    context.read<EMRNavigationController>().selectChartEpisode(
          chartId: option.chartId,
          episodeId: option.episodeId,
        );
  }

  Future<void> _open() async {
    final items = _items;
    if (items.isEmpty) return;
    final box = _boxKey.currentContext!.findRenderObject() as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final topLeft = box.localToGlobal(Offset(0, box.size.height + 4),
        ancestor: overlay);
    final picked = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(
        topLeft & Size(box.size.width, 0),
        Offset.zero & overlay.size,
      ),
      constraints: BoxConstraints(minWidth: box.size.width),
      color: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      items: [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 34,
            child: Text(
              items[i].label,
              style: TextStyle(
                fontSize: FontSize.s11,
                fontWeight: i == _selected ? FontWeight.w600 : FontWeight.w400,
                color: i == _selected
                    ? ColorManager.bluebottom
                    : ColorManager.mediumgrey,
              ),
            ),
          ),
      ],
    );
    if (picked == null || picked == _selected || !mounted) return;
    setState(() => _selected = picked);
    _apply(items[picked]);
    widget.onChanged?.call(items[picked]);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final label = _loading
        ? 'Loading episodes...'
        : items.isEmpty
            ? 'No episodes'
            : items[_selected].label;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        key: _boxKey,
        borderRadius: BorderRadius.circular(6),
        onTap: _open,
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 12, right: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFC9C9C9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
            color: Colors.white,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: FontSize.s10,
                  fontWeight: FontWeight.w500,
                  color: ColorManager.darkgrey,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_drop_down,
                  size: 22, color: ColorManager.bluebottom),
            ],
          ),
        ),
      ),
    );
  }
}
