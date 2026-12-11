import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/competed_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/timesheet_tab/timesheet_popup/pending_visit_popup.dart';

/// Which tab [DayVisitsPopup] opens on.
enum DayVisitsTab { pending, completed }

/// Timesheet: one day's visits. The title is the date (e.g. "December 1"),
/// with Pending and Completed tabs, so the clinician can see both whichever
/// count they clicked.
class DayVisitsPopup extends StatelessWidget {
  /// The calendar day.
  final DateTime day;

  /// The tab shown first: the one whose count was clicked.
  final DayVisitsTab initialTab;

  /// The counts from the calendar cell, shown in the tab labels.
  final int pendingCount;
  final int completedCount;

  /// Loaders for tests; default to the timesheet API.
  final Future<PendingVisitsPopupData?> Function(BuildContext, String)?
      pendingLoader;
  final Future<List<CompletedVisitsPopupData>> Function(BuildContext, String)?
      completedLoader;

  const DayVisitsPopup({
    super.key,
    required this.day,
    this.initialTab = DayVisitsTab.pending,
    this.pendingCount = 0,
    this.completedCount = 0,
    this.pendingLoader,
    this.completedLoader,
  });

  /// The day as the API wants it: yyyy-MM-dd.
  String get _apiDate => DateFormat('yyyy-MM-dd').format(day);

  @override
  Widget build(BuildContext context) {
    final blue = ColorManager.blueprime;
    return DialogueTemplateNoButtonsColoum(
      width: 450,
      height: 400,
      title: DateFormat('MMMM d').format(day),
      body: [
        DefaultTabController(
          length: 2,
          initialIndex: initialTab.index,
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
                  Tab(height: 34, text: 'Pending ($pendingCount)'),
                  Tab(height: 34, text: 'Completed ($completedCount)'),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 270,
                child: TabBarView(
                  children: [
                    PendingVisitsList(date: _apiDate, loader: pendingLoader),
                    CompletedVisitsList(date: _apiDate, loader: completedLoader),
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
