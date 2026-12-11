import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/competed_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/pending_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// Which tab [DayVisitsPopup] opens on.
enum DayVisitsTab { pending, completed }

/// Timesheet: one day's visits. The title is the date (e.g. "December 1"),
/// with Pending and Completed tabs, so the clinician can see both whichever
/// count they clicked. Each tab's count is the number of rows it lists (the
/// calendar's count until the list loads).
class DayVisitsPopup extends StatefulWidget {
  /// The calendar day.
  final DateTime day;

  /// The tab shown first: the one whose count was clicked.
  final DayVisitsTab initialTab;

  /// The counts from the calendar cell, shown until the lists load.
  final int pendingCount;
  final int completedCount;

  /// Loaders for tests; default to the timesheet API.
  final Future<PendingVisitsPopupData?> Function(BuildContext, String)?
      pendingLoader;
  final Future<List<CompletedVisitsPopupData>> Function(BuildContext, String)?
      completedLoader;

  /// What a row tap does with its visit id; defaults to closing this popup
  /// and opening that visit's Visit Details. Tests pass a fake.
  final ValueChanged<int>? onOpenVisit;

  const DayVisitsPopup({
    super.key,
    required this.day,
    this.initialTab = DayVisitsTab.pending,
    this.pendingCount = 0,
    this.completedCount = 0,
    this.pendingLoader,
    this.completedLoader,
    this.onOpenVisit,
  });

  @override
  State<DayVisitsPopup> createState() => _DayVisitsPopupState();
}

class _DayVisitsPopupState extends State<DayVisitsPopup> {
  late int _pending = widget.pendingCount;
  late int _completed = widget.completedCount;

  /// The day as the API wants it: yyyy-MM-dd.
  String get _apiDate => DateFormat('yyyy-MM-dd').format(widget.day);

  void _setPending(int n) {
    if (mounted && n != _pending) setState(() => _pending = n);
  }

  void _setCompleted(int n) {
    if (mounted && n != _completed) setState(() => _completed = n);
  }

  /// A row tap: close this popup, then show Visit Details over the
  /// Timesheet (the same overlay the Calendar and Dashboard open).
  void _openVisit(int visitId) {
    final custom = widget.onOpenVisit;
    if (custom != null) return custom(visitId);
    final nav = context.read<EMRNavigationController>();
    Navigator.of(context).pop();
    nav.passVisitId(id: visitId);
    nav.openVisit();
  }

  @override
  Widget build(BuildContext context) {
    final blue = ColorManager.blueprime;
    // Was 480 x 520; bigger so names, visit types and times fit, but never
    // larger than the window. The list gets what the title and tabs leave.
    final screen = MediaQuery.sizeOf(context);
    final width = (screen.width - 40).clamp(320.0, 600.0);
    final height = (screen.height - 40).clamp(360.0, 640.0);
    return DialogueTemplateNoButtonsColoum(
      width: width,
      height: height,
      title: DateFormat('MMMM d').format(widget.day),
      body: [
        DefaultTabController(
          length: 2,
          initialIndex: widget.initialTab.index,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                labelColor: blue,
                unselectedLabelColor: Colors.grey.shade600,
                indicatorColor: blue,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.grey.shade200,
                labelStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                unselectedLabelStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                tabs: [
                  Tab(height: 34, text: 'Pending ($_pending)'),
                  Tab(height: 34, text: 'Completed ($_completed)'),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: height - 150,
                child: TabBarView(
                  children: [
                    PendingVisitsList(
                      date: _apiDate,
                      loader: widget.pendingLoader,
                      onLoaded: _setPending,
                      onOpenVisit: _openVisit,
                    ),
                    CompletedVisitsList(
                      date: _apiDate,
                      loader: widget.completedLoader,
                      onLoaded: _setCompleted,
                      onOpenVisit: _openVisit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
