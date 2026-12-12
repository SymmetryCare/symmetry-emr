import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/timesheet_tab_manager/timesheet_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/timesheet_visit_parts.dart';

class CompletedVisitsPopup extends StatelessWidget {
  final String date;
  const CompletedVisitsPopup({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtonsColoum(
      width: 450,
      height: 460,
      title: 'Completed Visits',
      body: [CompletedVisitsList(date: date)],
    );
  }
}

/// A day's completed visits (loading, empty state and rows). Used by
/// [CompletedVisitsPopup] and the Completed tab of the Timesheet day popup.
class CompletedVisitsList extends StatefulWidget {
  /// The day, as yyyy-MM-dd.
  final String date;

  /// Loads the visits; defaults to the timesheet API. Tests pass a fake.
  final Future<List<CompletedVisitsPopupData>> Function(
      BuildContext context, String date)? loader;

  /// Told how many visits loaded, so the tab count matches the rows.
  final ValueChanged<int>? onLoaded;

  /// Called with a row's visit id when the row is tapped (opens Visit
  /// Details). Null = rows are not tappable.
  final ValueChanged<int>? onOpenVisit;

  const CompletedVisitsList({
    super.key,
    required this.date,
    this.loader,
    this.onLoaded,
    this.onOpenVisit,
  });

  @override
  State<CompletedVisitsList> createState() => _CompletedVisitsListState();
}

class _CompletedVisitsListState extends State<CompletedVisitsList>
    with AutomaticKeepAliveClientMixin {
  List<CompletedVisitsPopupData>? _visits;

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
        await (widget.loader ?? getCompletedVisitsPopup)(context, widget.date);
    if (!mounted) return;
    setState(() => _visits = data);
    widget.onLoaded?.call(data.length);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final visits = _visits;
    return EmrLoadSwitch(
      loading: visits == null,
      skeleton: const SizedBox(height: 200, child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 3, padding: EdgeInsets.zero)),
      builder: (context) {
        if (visits!.isEmpty) {
          return const SizedBox(
            height: 200,
            child: Center(
              child: Text(
                'No completed visits!',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          );
        }
        return TimesheetVisitListView(
          itemCount: visits.length,
          itemBuilder: (_, i) => TimesheetVisitTapTarget(
            visitId: visits[i].visitId,
            onOpenVisit: widget.onOpenVisit,
            child: _CompletedVisitRow(
              visitNumber: i + 1,
              data: visits[i],
            ),
          ),
        );
      },
    );
  }
}

// ── Single completed visit row ────────────────────────────────────────────────

class _CompletedVisitRow extends StatelessWidget {
  final int visitNumber;
  final CompletedVisitsPopupData data;

  const _CompletedVisitRow({
    required this.visitNumber,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade300, width: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          TimesheetVisitTypeStrip(typeOfVisit: data.visitTypeName),
          const SizedBox(width: 10),

          // ── Avatar ────────────────────────────────────────────────────────
          EmrAvatar(url: data.patientImgUrl, name: data.patientName, radius: 18),
          const SizedBox(width: 10),

          // ── Visit number + name + visit type ──────────────────────────────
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
                  data.patientName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.visitTypeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                TimesheetStatusChips(
                  status: data.status ?? 'Completed',
                  paid: data.paid,
                ),
              ],
            ),
          ),

          // ── Amount ────────────────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Text(
              data.visitCharge != null
                  ? '\$${data.visitCharge!.toStringAsFixed(0)}'
                  : '-',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF43A047),
              ),
            ),
          ),

          // ── Date + Time ───────────────────────────────────────────────────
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
                        data.visitDate,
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
                  '${data.timeFrom}–${data.timeTo}',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.blue.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // ── Circular progress ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(right: AppPadding.p5),
            child: _CircularProgressBadge(percent: data.completionPercentage),
          ),
        ],
      ),
    );
  }
}

// ── Circular progress badge ───────────────────────────────────────────────────

class _CircularProgressBadge extends StatelessWidget {
  final int percent;

  const _CircularProgressBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: percent / 100,
            strokeWidth: 5.5,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(
              Color(0xFF43A047),
            ),
          ),
          Center(
            child: Text(
              '$percent%',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Color(0xFF43A047),
              ),
            ),
          ),
        ],
      ),
    );
  }
}