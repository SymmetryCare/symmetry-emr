import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import 'dashboard_summary_model.dart';
import 'doc_filter_panel.dart';
import 'emr_note_flip.dart';
import 'widgets/constants/progress_circular_const.dart';

part 'widgets/list_screen_late_doc.dart';
part 'widgets/calender_screen_late_doc.dart';

const _blue = Color(0xFF0089B3);
const _ink = Color(0xFF686464);
const _headerFill = Color(0xFFE8F4F8);
const _rule = Color(0xFFE8E8E8);
final _dateFormat = DateFormat('MM/dd/yyyy');

TextStyle _label(double size,
        {FontWeight weight = FontWeight.w400, Color color = _ink}) =>
    TextStyle(fontSize: size, height: 1.4, fontWeight: weight, color: color);

class LateDocumentationView extends StatefulWidget {
  const LateDocumentationView({
    super.key,
    required this.visits,
    required this.patients,
    required this.loadPendingVisits,
    required this.dueLabel,
    this.onOpenPatient,
    this.onOpenForm,
  }) : pending = false;

  const LateDocumentationView.pending({
    super.key,
    required this.visits,
    required this.patients,
    required this.loadPendingVisits,
    required this.dueLabel,
    this.onOpenPatient,
    this.onOpenForm,
  }) : pending = true;

  static const headerColor = _blue;
  final List<SummaryVisit> visits;
  final List<AssignedPatientData> patients;
  final Future<PendingVisitsPopupData?> Function(String date) loadPendingVisits;
  final String? Function(DateTime? dueAt) dueLabel;
  final bool pending;

  /// A row without a note: opens the patient's chart.
  final ValueChanged<SummaryVisit>? onOpenPatient;

  /// The % complete: opens the visit's note (form).
  final ValueChanged<SummaryVisit>? onOpenForm;

  @override
  State<LateDocumentationView> createState() => _LateDocumentationViewState();
}

class _LateDocumentationViewState extends State<LateDocumentationView> {
  final _search = TextEditingController();
  final _listScroll = ScrollController();
  final _dayDetails = <String, Future<Map<int, PendingVisitItemData>>>{};
  DocFilterSelection _filters = const DocFilterSelection();

  /// Header sort (any column); null = the order they came in.
  EmrColumnSort? _sort;

  /// Day details already loaded, so % Complete can sort by them.
  final _loadedDetails = <String, Map<int, PendingVisitItemData>>{};

  /// % Complete column index in the list.
  static const _percentColumn = 4;

  String get _kind => widget.pending ? 'pending' : 'late';

  @override
  void dispose() {
    _search.dispose();
    _listScroll.dispose();
    super.dispose();
  }

  void _refreshList() {
    if (_listScroll.hasClients) _listScroll.jumpTo(0);
    setState(() {});
  }

  Future<Map<int, PendingVisitItemData>> _loadDay(String day) async {
    try {
      final response = await widget
          .loadPendingVisits(day)
          .timeout(const Duration(seconds: 15));
      final byId = {
        for (final item in response?.visits ?? const <PendingVisitItemData>[])
          if (item.visitId > 0) item.visitId: item,
      };
      _loadedDetails[day] = byId;
      // Re-sort once a day's % arrives while sorted by % Complete.
      if (mounted && _sort?.column == _percentColumn) setState(() {});
      return byId;
    } catch (_) {
      return const {};
    }
  }

  /// The row's % complete: the visit's own, else its day details' (when
  /// loaded). Null (sorts last) when unknown or out of range.
  int? _percentOf(_LateRow row) {
    final from = row.visit.from;
    final value = row.visit.completionPercentage ??
        (from == null
            ? null
            : row
                .matchDetails(_loadedDetails[ClinicTime.ymd(from)])
                ?.reportedCompletionPercentage);
    return value == null || value < 0 || value > 100 ? null : value;
  }

  /// The value a header sort orders [row] by.
  Comparable<Object?>? _sortKey(_LateRow row, int column) {
    switch (column) {
      case 0:
        return row.name;
      case 1:
        return row.visit.visitType;
      case 2:
        return row.visit.documentDate;
      case 3:
        return row.insurance;
      default:
        return _percentOf(row);
    }
  }

  Future<Map<int, PendingVisitItemData>>? _details(SummaryVisit visit) {
    final date = visit.from;
    if (date == null || visit.visitId <= 0) return null;
    final day = ClinicTime.ymd(date);
    return _dayDetails.putIfAbsent(day, () => _loadDay(day));
  }

  Future<void> _showFilters(List<_LateRow> rows) {
    List<String> distinct(Iterable<String> values) =>
        {...values.where((v) => v.isNotEmpty)}.toList()..sort();
    return showDocFilterPanel(
      context,
      forms: distinct(rows.map((row) => row.visit.visitType)),
      insurances: distinct(rows.map((row) => row.insurance)),
      selection: _filters,
      onChanged: (selection) {
        if (!mounted) return;
        _filters = selection;
        _refreshList();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final patients = {
      for (final patient in widget.patients) patient.patientId: patient
    };
    final rows = [
      for (final visit in widget.visits)
        _LateRow(visit, patients[visit.patientId])
    ];
    final terms = _search.text.trim().toLowerCase().split(RegExp(r'\s+'));
    final filtered = rows.where((row) {
      return _filters.matches(
              form: row.visit.visitType, insurance: row.insurance) &&
          terms.every(row.searchText.contains);
    }).toList();
    final sort = _sort;
    final sorted = sort == null
        ? filtered
        : sort.apply(filtered, (row) => _sortKey(row, sort.column));
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math
            // One scale for Late, Today's Documentation and Needs Correction,
            // so their text is the same size.
            .min(constraints.maxWidth / 810,
                constraints.maxHeight / 555)
            .clamp(.8, 1.35)
            .toDouble();
        const searchFontSize = 13.0;
        final searchStyle = _label(searchFontSize);
        final textScaler = MediaQuery.textScalerOf(context);
        // Keep the field height while giving the larger text its full line height.
        final searchPadding = math.max(
          0.0,
          8 * scale -
              (textScaler.scale(searchFontSize) - textScaler.scale(10 * scale)) *
                  searchStyle.height! /
                  2,
        );
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: 0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _search,
                              onChanged: (_) => _refreshList(),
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
                                        onPressed: () {
                                          _search.clear();
                                          _refreshList();
                                        },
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
                            tooltip: 'Filter $_kind documentation',
                            icon: Icon(Icons.filter_alt, size: 24 * scale),
                            color: _filters.isEmpty ? _ink : _blue,
                            onPressed: () => _showFilters(rows),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Expanded(
                      flex: 3,
                      // Tab text at the dashboard's size, as the list.
                      child: EmrDialogFullText(
                        scale: scale,
                        child: TabBar(
                          dividerColor: Colors.transparent,
                          indicatorColor: _blue,
                          indicatorSize: TabBarIndicatorSize.tab,
                          labelColor: _blue,
                          unselectedLabelColor: _ink,
                          labelStyle: _label(10 * scale, weight: FontWeight.w700),
                          tabs: [
                            Tab(height: 32 * scale, text: 'List'),
                            Tab(height: 32 * scale, text: 'Calendar'),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
              SizedBox(height: 21 * scale),
              Expanded(
                child: EmrDialogFullText(scale: scale, child: TabBarView(
                  children: [
                    _LateList(
                      rows: sorted,
                      sort: _sort,
                      onSort: (column) {
                        _sort = EmrColumnSort.next(_sort, column);
                        // % can come from day details: load every day now,
                        // not only the rows scrolled into view.
                        if (_sort?.column == _percentColumn) {
                          for (final row in filtered) {
                            _details(row.visit);
                          }
                        }
                        _refreshList();
                      },
                      scale: scale,
                      controller: _listScroll,
                      details: _details,
                      pending: widget.pending,
                      dueLabel: widget.dueLabel,
                      onOpenPatient: widget.onOpenPatient,
                      onOpenForm: widget.onOpenForm,
                      empty: rows.isEmpty
                          ? 'No $_kind documentation.'
                          : 'No matching $_kind documentation.',
                    ),
                    _LateCalendar(
                      rows: filtered,
                      allVisits: widget.visits,
                      scale: scale,
                      details: _details,
                      dueLabel: widget.dueLabel,
                      pending: widget.pending,
                      onOpenPatient: widget.onOpenPatient,
                      onOpenForm: widget.onOpenForm,
                    ),
                  ],
                )),
              ),
            ],
          ),
        );
      },
    );
  }
}

typedef _LoadDetails = Future<Map<int, PendingVisitItemData>>? Function(
    SummaryVisit);

class _LateRow {
  const _LateRow(this.visit, this.patient);
  final SummaryVisit visit;
  final AssignedPatientData? patient;
  String get name => visit.patientName.isEmpty
      ? patient?.patientName ?? ''
      : visit.patientName;
  String get mrn =>
      visit.mrn.isEmpty ? patient?.mrn?.toString() ?? '' : visit.mrn;
  String get imgUrl => visit.imgUrl.startsWith('http')
      ? visit.imgUrl
      : patient?.imgUrl ?? '';
  String get diagnosis => patient?.primaryDiagnosis ?? '';
  String get insurance => patient?.insurance ?? '';
  String get searchText => [name, mrn, diagnosis, insurance, visit.visitType]
      .join(' ')
      .toLowerCase();

  PendingVisitItemData? matchDetails(Map<int, PendingVisitItemData>? byId) {
    final detail = byId?[visit.visitId];
    if (detail != null &&
        detail.patientId > 0 &&
        visit.patientId > 0 &&
        detail.patientId != visit.patientId) {
      return null;
    }
    return detail;
  }
}

class _LateAvatar extends StatelessWidget {
  const _LateAvatar(
      {required this.name, required this.url, required this.radius});
  final String name;
  final String url;
  final double radius;
  @override
  Widget build(BuildContext context) =>
      EmrAvatar(url: url, name: name, radius: radius);
}

class _LateProgress extends StatelessWidget {
  const _LateProgress(
      {required this.percent,
      required this.size,
      this.pending = false,
      this.onTap});
  final int? percent;
  final double size;
  final bool pending;

  /// Opens the visit's note.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ring = _ring();
    if (onTap == null) return ring;
    // Its own tap target, so the row's tap (note / patient) doesn't fire.
    return Tooltip(
      message: 'Open form',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ring,
        ),
      ),
    );
  }

  Widget _ring() {
    final value = percent;
    if (value == null || value < 0 || value > 100) {
      return Tooltip(
        message: 'Completion unavailable',
        child: SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: const Color(0xFFD7D7D7), width: size * .12),
            ),
            child: Center(child: Text('—', style: _label(size * .24))),
          ),
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: FittedBox(
        child: AppCircularProgress(
          percentage: value.toDouble(),
          progressColor: pending ? const Color(0xFF1095BE) : _blue,
          trackColor: pending ? const Color(0xFFD7D7D7) : null,
          size: 47,
        ),
      ),
    );
  }
}
