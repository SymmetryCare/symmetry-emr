import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// One chart + episode the clinician can switch the patient chart to.
///
/// TODO(backend): build this from the patient's charts/episodes API
/// (chart_id, episode_id, start date, end date). The referral model already
/// has `Episode` (patient_episode_id, chart_id, episode_id) in
/// `chart_patient_referral_data_model.dart` but no dates — ask backend to add
/// `episode_start_date` / `episode_end_date`.
class ChartEpisodeOption {
  final int chartNo;
  final int episodeNo;
  final int chartId;
  final int episodeId;
  final DateTime start;
  final DateTime end;

  const ChartEpisodeOption({
    required this.chartNo,
    required this.episodeNo,
    required this.chartId,
    required this.episodeId,
    required this.start,
    required this.end,
  });

  /// "Ch #1 Ep #1:04/29/2025-06/27/2025"
  String get label => 'Ch #$chartNo Ep #$episodeNo:${_fmt(start)}-${_fmt(end)}';

  static String _fmt(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}/${d.year}';
}

/// Static sample episodes until the API is wired.
/// TODO(backend): remove once the episodes list comes from the API.
final List<ChartEpisodeOption> sampleChartEpisodes = [
  ChartEpisodeOption(
    chartNo: 1, episodeNo: 1, chartId: 1, episodeId: 1,
    start: DateTime(2025, 4, 29), end: DateTime(2025, 6, 27),
  ),
  ChartEpisodeOption(
    chartNo: 1, episodeNo: 2, chartId: 1, episodeId: 2,
    start: DateTime(2025, 6, 28), end: DateTime(2025, 8, 26),
  ),
  ChartEpisodeOption(
    chartNo: 2, episodeNo: 1, chartId: 2, episodeId: 3,
    start: DateTime(2025, 9, 10), end: DateTime(2025, 11, 8),
  ),
];

/// "Ch #1 Ep #1:04/29/2025-06/27/2025 ▾" picker shown above the patient
/// header on the patient details screen.
class PatientChartEpisodeDropdown extends StatefulWidget {
  /// TODO(backend): pass the patient's real episodes here.
  final List<ChartEpisodeOption>? episodes;

  /// TODO(backend): on change, update the selected chart/episode in
  /// EMRNavigationController so every chart tab reloads with the new
  /// chartId / episodeId.
  final ValueChanged<ChartEpisodeOption>? onChanged;

  const PatientChartEpisodeDropdown({super.key, this.episodes, this.onChanged});

  @override
  State<PatientChartEpisodeDropdown> createState() =>
      _PatientChartEpisodeDropdownState();
}

class _PatientChartEpisodeDropdownState
    extends State<PatientChartEpisodeDropdown> {
  final GlobalKey _boxKey = GlobalKey();
  int _selected = 0;

  List<ChartEpisodeOption> get _items =>
      widget.episodes ?? sampleChartEpisodes;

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
    widget.onChanged?.call(items[picked]);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final label = items.isEmpty ? 'No episodes' : items[_selected].label;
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
