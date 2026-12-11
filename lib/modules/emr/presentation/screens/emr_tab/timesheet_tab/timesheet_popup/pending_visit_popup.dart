import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/timesheet_tab_manager/timesheet_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/timesheet_visit_parts.dart';

class PendingVisitsPopup extends StatelessWidget {
  final String date;

  const PendingVisitsPopup({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtonsColoum(
      width: 450,
      height: 460,
      title: 'Pending Visits',
      body: [PendingVisitsList(date: date)],
    );
  }
}

/// A day's pending visits (loading, empty state and rows). Used by
/// [PendingVisitsPopup] and the Pending tab of the Timesheet day popup.
class PendingVisitsList extends StatefulWidget {
  /// The day, as yyyy-MM-dd.
  final String date;

  /// Loads the visits; defaults to the timesheet API. Tests pass a fake.
  final Future<PendingVisitsPopupData?> Function(
      BuildContext context, String date)? loader;

  /// Told how many visits loaded, so the tab count matches the rows.
  final ValueChanged<int>? onLoaded;

  /// Called with a row's visit id when the row is tapped (opens Visit
  /// Details). Null = rows are not tappable.
  final ValueChanged<int>? onOpenVisit;

  const PendingVisitsList({
    super.key,
    required this.date,
    this.loader,
    this.onLoaded,
    this.onOpenVisit,
  });

  @override
  State<PendingVisitsList> createState() => _PendingVisitsListState();
}

class _PendingVisitsListState extends State<PendingVisitsList>
    with AutomaticKeepAliveClientMixin {
  bool _isLoading = true;
  List<PendingVisitItemData> _visits = [];

  // Kept alive so switching tabs doesn't reload the list.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data =
        await (widget.loader ?? getPendingVisitsPopup)(context, widget.date);
    if (!mounted) return;
    setState(() {
      _visits = data?.visits ?? [];
      _isLoading = false;
    });
    widget.onLoaded?.call(_visits.length);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return EmrLoadSwitch(
      loading: _isLoading,
      skeleton: const SizedBox(
        height: 200,
        child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 3, padding: EdgeInsets.zero),
      ),
      builder: (_) => _visits.isEmpty
          ? const SizedBox(
              height: 200,
              child: Center(
                child: Text(
                  'No pending visits!',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            )
          : TimesheetVisitListView(
              itemCount: _visits.length,
              itemBuilder: (_, i) => TimesheetVisitTapTarget(
                visitId: _visits[i].visitId,
                onOpenVisit: widget.onOpenVisit,
                child: _PendingVisitRow(item: _visits[i], visitNumber: i + 1),
              ),
            ),
    );
  }
}

// ── Single pending visit row ──────────────────────────────────────────────────

class _PendingVisitRow extends StatelessWidget {
  final PendingVisitItemData item;
  final int visitNumber;

  const _PendingVisitRow({required this.item, required this.visitNumber});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          TimesheetVisitTypeStrip(typeOfVisit: item.visitTypeName),
          const SizedBox(width: 10),

          // ── Avatar ────────────────────────────────────────────────────
          EmrAvatar(url: item.patientImgUrl, name: item.patientName, radius: 18),
          const SizedBox(width: 10),

          // ── Visit number + name + visit type ──────────────────────────
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visit $visitNumber',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.patientName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.visitTypeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                TimesheetStatusChips(
                  status: item.status ?? 'Pending',
                  paid: item.paid,
                ),
              ],
            ),
          ),

          // ── Amount ────────────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Text(
              item.visitCharge != null
                  ? '\$${item.visitCharge!.toStringAsFixed(2)}'
                  : '--',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.blue.shade600,
              ),
            ),
          ),

          // ── Date + Time ───────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Was: Icon(Icons.calendar_today, size: 11, blue.shade400).
                    const TimesheetDateIcon(),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        item.visitDate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.blue.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.timeFrom}–${item.timeTo}',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.blue.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // ── Circular progress badge ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(right: AppPadding.p5),
            child: _PendingProgressBadge(percent: item.completionPercentage),
          ),

        ],
      ),
    );
  }
}

// ── Circular progress badge ───────────────────────────────────────────────────

class _PendingProgressBadge extends StatelessWidget {
  final int percent;

  const _PendingProgressBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    final double value = percent / 100.0;
    const Color activeColor = Color(0xFF00ACC1);

    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: value,
            strokeWidth: 5.5,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(activeColor),
          ),
          Center(
            child: Text(
              '$percent%',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: activeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}