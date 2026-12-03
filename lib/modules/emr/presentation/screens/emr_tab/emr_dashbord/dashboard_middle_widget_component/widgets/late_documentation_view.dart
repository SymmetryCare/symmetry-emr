import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import 'dashboard_summary_model.dart';
import 'widgets/constants/progress_circular_const.dart';

part 'widgets/list_screen_late_doc.dart';
part 'widgets/calender_screen_late_doc.dart';

const _blue = Color(0xFF0089B3);
const _ink = Color(0xFF686464);
const _headerFill = Color(0xFFE8F4F8);
const _rule = Color(0xFFE8E8E8);
const _selectedFill = Color(0xFFFFEFEF);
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
    required this.onOpenVisit,
    required this.dueLabel,
  }) : pending = false;

  const LateDocumentationView.pending({
    super.key,
    required this.visits,
    required this.patients,
    required this.loadPendingVisits,
    required this.onOpenVisit,
    required this.dueLabel,
  }) : pending = true;

  static const headerColor = _blue;
  final List<SummaryVisit> visits;
  final List<AssignedPatientData> patients;
  final Future<PendingVisitsPopupData?> Function(String date) loadPendingVisits;
  final ValueChanged<int> onOpenVisit;
  final String? Function(DateTime? dueAt) dueLabel;
  final bool pending;

  @override
  State<LateDocumentationView> createState() => _LateDocumentationViewState();
}

class _LateDocumentationViewState extends State<LateDocumentationView> {
  final _search = TextEditingController();
  final _listScroll = ScrollController();
  final _dayDetails = <String, Future<Map<int, PendingVisitItemData>>>{};
  (String?, String?) _filters = (null, null);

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
      return {
        for (final item in response?.visits ?? const <PendingVisitItemData>[])
          if (item.visitId > 0) item.visitId: item,
      };
    } catch (_) {
      return const {};
    }
  }

  Future<Map<int, PendingVisitItemData>>? _details(SummaryVisit visit) {
    final date = visit.from;
    if (date == null || visit.visitId <= 0) return null;
    final day = ClinicTime.ymd(date);
    return _dayDetails.putIfAbsent(day, () => _loadDay(day));
  }

  Future<void> _showFilters(List<_LateRow> rows) async {
    final forms = {
      for (final row in rows)
        if (row.visit.visitType.isNotEmpty) row.visit.visitType
    }.toList()
      ..sort();
    final insurances = {
      for (final row in rows)
        if (row.insurance.isNotEmpty) row.insurance
    }.toList()
      ..sort();
    var (form, insurance) = _filters;
    final selection = await showDialog<(String?, String?)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, update) => AlertDialog(
          title: Text('Filter $_kind documentation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                isExpanded: true,
                value: forms.contains(form) ? form : null,
                hint: const Text('All forms'),
                items: [
                  const DropdownMenuItem(child: Text('All forms')),
                  for (final value in forms)
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: (value) => update(() => form = value),
              ),
              DropdownButton<String>(
                isExpanded: true,
                value: insurances.contains(insurance) ? insurance : null,
                hint: const Text('All insurance'),
                items: [
                  const DropdownMenuItem(child: Text('All insurance')),
                  for (final value in insurances)
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: (value) => update(() => insurance = value),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop((null, null)),
                child: const Text('Clear')),
            TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop((form, insurance)),
                child: const Text('Apply')),
          ],
        ),
      ),
    );
    if (!mounted || selection == null) return;
    _filters = selection;
    _refreshList();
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
      final (form, insurance) = _filters;
      return (form == null || row.visit.visitType == form) &&
          (insurance == null || row.insurance == insurance) &&
          terms.every(row.searchText.contains);
    }).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math
            .min(constraints.maxWidth / (widget.pending ? 810 : 760),
                constraints.maxHeight / 555)
            .clamp(.8, 1.35)
            .toDouble();
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: widget.pending ? 0 : 8 * scale),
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
                              style: _label(10 * scale),
                              decoration: InputDecoration(
                                hintText: 'Search',
                                hintStyle: _label(10 * scale),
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
                                    EdgeInsets.symmetric(vertical: 8 * scale),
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
                            color: _filters == (null, null) ? _ink : _blue,
                            onPressed: () => _showFilters(rows),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Expanded(
                      flex: 3,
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
                    const Spacer(),
                  ],
                ),
              ),
              SizedBox(height: (widget.pending ? 21 : 15) * scale),
              Expanded(
                child: TabBarView(
                  children: [
                    _LateList(
                      rows: filtered,
                      scale: scale,
                      controller: _listScroll,
                      details: _details,
                      onOpenVisit: widget.onOpenVisit,
                      pending: widget.pending,
                      dueLabel: widget.dueLabel,
                      empty: rows.isEmpty
                          ? 'No $_kind documentation.'
                          : 'No matching $_kind documentation.',
                    ),
                    _LateCalendar(
                      rows: filtered,
                      allVisits: widget.visits,
                      scale: scale,
                      details: _details,
                      onOpen: widget.onOpenVisit,
                      dueLabel: widget.dueLabel,
                      pending: widget.pending,
                    ),
                  ],
                ),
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
  const _LateAvatar({required this.name, required this.radius});
  final String name;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFFBE6BE),
        child: Text(EmrAvatar.initialsOf(name),
            style: _label(radius * .75, weight: FontWeight.w700)),
      );
}

class _LateProgress extends StatelessWidget {
  const _LateProgress(
      {required this.percent, required this.size, this.pending = false});
  final int? percent;
  final double size;
  final bool pending;
  @override
  Widget build(BuildContext context) {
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
