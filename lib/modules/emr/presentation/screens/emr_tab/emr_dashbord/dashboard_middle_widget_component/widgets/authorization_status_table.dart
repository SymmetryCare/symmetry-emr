import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import 'dashboard_summary_model.dart';

class AuthorizationStatusTable extends StatefulWidget {
  const AuthorizationStatusTable({
    super.key,
    required this.rows,
    required this.patients,
    required this.onOpenPatient,
  });

  static const headerColor = Color(0xFF0089B3);

  final List<SummaryAuth> rows;
  final List<AssignedPatientData> patients;
  final ValueChanged<SummaryAuth> onOpenPatient;

  @override
  State<AuthorizationStatusTable> createState() =>
      _AuthorizationStatusTableState();
}

class _AuthorizationStatusTableState extends State<AuthorizationStatusTable> {
  static const _ink = Color(0xFF686464);
  static const _columns = [34, 20, 22, 24];
  static const _headings = [
    'Patient Name',
    'Current Auth',
    'Requested Auth',
    'Auth Status',
  ];
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _horizontal = ScrollController();

  /// Auth Status filter; null = all statuses.
  String? _statusFilter;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  void _filter() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final patients = {
      for (final patient in widget.patients) patient.patientId: patient,
    };
    final terms = _search.text.trim().toLowerCase().split(RegExp(r'\s+'));
    final statuses = _statusOptions(widget.rows);
    final statusFilter =
        statuses.contains(_statusFilter) ? _statusFilter : null;
    final rows = widget.rows.where((row) {
      if (statusFilter != null && _status(row.status) != statusFilter) {
        return false;
      }
      final patient = patients[row.patientId];
      final haystack = [
        row.patientName,
        row.mrn,
        row.insurance,
        patient?.patientName,
        patient?.mrn,
        patient?.primaryDiagnosis,
        _status(row.status),
      ].where((value) => value != null).join(' ').toLowerCase();
      return terms.every(haystack.contains);
    }).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math
            .min(constraints.maxWidth / 570, constraints.maxHeight / 480)
            .clamp(.85, 1.5)
            .toDouble();
        final tableWidth = math.max(constraints.maxWidth, 550 * scale);
        final table = SizedBox(
          width: tableWidth,
          child: _table(rows, patients, scale),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search on the left, Status filter on the right (lined up with
            // the table's right edge, which leaves a gutter for the scrollbar).
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 329 * scale),
                      child: TextField(
                        controller: _search,
                        onChanged: (_) => _filter(),
                        style: TextStyle(color: _ink, fontSize: 11 * scale),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle:
                              TextStyle(color: _ink, fontSize: 10 * scale),
                          prefixIcon:
                              Icon(Icons.search, size: 17 * scale, color: _ink),
                          prefixIconConstraints:
                              BoxConstraints(minWidth: 38 * scale),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  iconSize: 15 * scale,
                                  onPressed: () {
                                    _search.clear();
                                    _filter();
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          suffixIconConstraints: BoxConstraints.tightFor(
                            width: 36 * scale,
                            height: 30 * scale,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF6F6F6),
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 9 * scale),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE8E8E8)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFE8E8E8)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12 * scale),
                _AuthStatusFilter(
                  options: statuses,
                  value: statusFilter,
                  scale: scale,
                  onChanged: (value) {
                    _statusFilter = value;
                    _filter();
                  },
                ),
                SizedBox(width: 27 * scale),
              ],
            ),
            SizedBox(height: 17 * scale),
            Expanded(
              child: tableWidth == constraints.maxWidth
                  ? table
                  : Scrollbar(
                      controller: _horizontal,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _horizontal,
                        scrollDirection: Axis.horizontal,
                        child: table,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _table(
    List<SummaryAuth> rows,
    Map<int?, AssignedPatientData> patients,
    double scale,
  ) {
    final gutter = 27 * scale;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(right: gutter),
          child: Container(
            constraints: BoxConstraints(minHeight: 33 * scale),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F4F8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: _row([
              for (final heading in _headings)
                Text(
                  heading,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 10 * scale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ]),
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? EmrEmptyState(
                  _search.text.trim().isNotEmpty || _statusFilter != null
                      ? 'No matching patients.'
                      : 'No patients waiting for authorization.',
                  icon: Icons.search,
                )
              : RawScrollbar(
                  controller: _scroll,
                  thumbVisibility: true,
                  interactive: true,
                  thumbColor: const Color(0xFFD5D5D5),
                  radius: const Radius.circular(6),
                  thickness: 5 * scale,
                  child: ListView.builder(
                    controller: _scroll,
                    padding: EdgeInsets.only(right: gutter),
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      final patient = patients[row.patientId];
                      final remaining =
                          patient?.authStatus?.authRemaining?.trim();
                      final currentAuth = remaining == null || remaining.isEmpty
                          ? row.currentAuth?.toString()
                          : remaining;
                      return InkWell(
                        onTap: () => widget.onOpenPatient(row),
                        child: Container(
                          constraints: BoxConstraints(minHeight: 90 * scale),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFE8E8E8)),
                            ),
                          ),
                          child: _row([
                            _PatientDetails(
                                row: row, patient: patient, scale: scale),
                            Tooltip(
                              message: 'Remaining authorized visits',
                              child: _value(currentAuth, scale),
                            ),
                            Tooltip(
                              message: 'Visits scheduled for the next 60 days',
                              child: _value('${row.requestedAuth ?? 0}', scale),
                            ),
                            AuthStatusText(_status(row.status), scale: scale),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _row(List<Widget> cells) => Row(
        children: [
          for (var index = 0; index < _columns.length; index++)
            Expanded(
              flex: _columns[index],
              child: Center(child: cells[index]),
            ),
        ],
      );

  Widget _value(String? value, double scale) => Text(
        value == null || value.isEmpty ? '—' : value,
        textAlign: TextAlign.center,
        style: TextStyle(color: _ink, fontSize: 9 * scale),
      );

  /// The statuses in [rows], in a fixed reading order (not submitted first,
  /// approved last); unknown ones go at the end alphabetically.
  List<String> _statusOptions(List<SummaryAuth> rows) {
    const order = [
      AuthStatusText.notSubmitted,
      AuthStatusText.submitted,
      AuthStatusText.pending,
      AuthStatusText.partial,
      AuthStatusText.rejected,
      AuthStatusText.approved,
    ];
    final found = {
      for (final row in rows)
        if (_status(row.status).isNotEmpty) _status(row.status),
    }.toList()
      ..sort((a, b) {
        final byColor = order
            .indexOf(AuthStatusText.colorFor(a))
            .compareTo(order.indexOf(AuthStatusText.colorFor(b)));
        return byColor != 0 ? byColor : a.compareTo(b);
      });
    return found;
  }

  String _status(String raw) {
    final value = raw.trim().replaceAll('_', ' ');
    return value.isEmpty ? '' : value[0].toUpperCase() + value.substring(1);
  }
}

/// Auth Status as coloured text (no pill or fill), so the state reads at a
/// glance:
/// approved green, partially approved amber, pending orange, submitted blue,
/// rejected/denied red, not submitted (and anything unknown) grey.
class AuthStatusText extends StatelessWidget {
  const AuthStatusText(this.label, {super.key, this.scale = 1});

  final String label;
  final double scale;

  static const approved = Color(0xFF15A37F);
  static const partial = Color(0xFFC98A00);
  static const pending = Color(0xFFE0812B);
  static const submitted = Color(0xFF1F8FD0);
  static const rejected = Color(0xFFD64545);
  static const notSubmitted = Color(0xFF8A94A3);

  static Color colorFor(String status) {
    final value = status.toLowerCase().replaceAll(RegExp(r'[_-]'), ' ').trim();
    if (value.contains('partial')) return partial;
    if (value.contains('not submitted') || value.contains('unsubmitted')) {
      return notSubmitted;
    }
    if (value.contains('reject') ||
        value.contains('denied') ||
        value.contains('declin')) {
      return rejected;
    }
    if (value.contains('approv') || value.contains('authoriz')) return approved;
    if (value.contains('pending') ||
        value.contains('review') ||
        value.contains('waiting')) {
      return pending;
    }
    if (value.contains('submit')) return submitted;
    return notSubmitted;
  }

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) {
      return Text('—',
          style:
              TextStyle(color: const Color(0xFF686464), fontSize: 9 * scale));
    }
    return Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: colorFor(label),
        fontSize: 9 * scale,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// "Status: All ▾" dropdown that filters by Auth Status.
class _AuthStatusFilter extends StatelessWidget {
  const _AuthStatusFilter({
    required this.options,
    required this.value,
    required this.scale,
    required this.onChanged,
  });

  final List<String> options;
  final String? value;
  final double scale;
  final ValueChanged<String?> onChanged;

  static const _ink = Color(0xFF686464);
  // PopupMenuButton can't return null as a choice, so "All" uses this.
  static const _all = '\u0000all';

  @override
  Widget build(BuildContext context) {
    Widget dot(String status) => Container(
          width: 7 * scale,
          height: 7 * scale,
          decoration: BoxDecoration(
            color: AuthStatusText.colorFor(status),
            shape: BoxShape.circle,
          ),
        );

    PopupMenuItem<String> item(String key, String label, Widget? leading) {
      final selected = (value ?? _all) == key;
      return PopupMenuItem<String>(
        value: key,
        height: 34,
        child: Row(children: [
          SizedBox(
            width: 18,
            child: selected
                ? const Icon(Icons.check,
                    size: 14, color: AuthorizationStatusTable.headerColor)
                : null,
          ),
          if (leading != null) ...[leading, const SizedBox(width: 8)],
          Text(label,
              style: TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              )),
        ]),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Filter by auth status',
      position: PopupMenuPosition.under,
      color: Colors.white,
      onSelected: (key) => onChanged(key == _all ? null : key),
      itemBuilder: (_) => [
        item(_all, 'All statuses', null),
        for (final status in options) item(status, status, dot(status)),
      ],
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 7 * scale),
        decoration: BoxDecoration(
          color:
              value == null ? const Color(0xFFF6F6F6) : const Color(0xFFE8F4F8),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value == null
                ? const Color(0xFFE8E8E8)
                : AuthorizationStatusTable.headerColor,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.filter_list, size: 14 * scale, color: _ink),
          SizedBox(width: 6 * scale),
          if (value != null) ...[dot(value!), SizedBox(width: 5 * scale)],
          Text(
            'Status: ${value ?? 'All'}',
            style: TextStyle(
              color: _ink,
              fontSize: 10 * scale,
              fontWeight: value == null ? FontWeight.w500 : FontWeight.w600,
            ),
          ),
          Icon(Icons.arrow_drop_down, size: 16 * scale, color: _ink),
        ]),
      ),
    );
  }
}

class _PatientDetails extends StatelessWidget {
  const _PatientDetails({
    required this.row,
    required this.patient,
    required this.scale,
  });

  static final _dateFormat = DateFormat('MM/dd/yyyy');
  final SummaryAuth row;
  final AssignedPatientData? patient;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final name =
        row.patientName.isEmpty ? patient?.patientName ?? '' : row.patientName;
    final mrn = row.mrn.isEmpty ? patient?.mrn?.toString() ?? '' : row.mrn;
    final diagnosis = patient?.primaryDiagnosis ?? '';
    final dob = ClinicTime.parse(patient?.dob);
    final today = ClinicTime.today();
    final age = dob == null || dob.isAfter(today)
        ? null
        : today.year -
            dob.year -
            (DateTime(today.year, dob.month, dob.day).isAfter(today) ? 1 : 0);
    final style = TextStyle(
      color: const Color(0xFF686464),
      fontSize: 10 * scale,
      height: 1.45,
    );
    return Padding(
      padding:
          EdgeInsets.symmetric(horizontal: 17 * scale, vertical: 8 * scale),
      child: Row(
        children: [
          EmrAvatar(
            url: row.imgUrl.startsWith('http')
                ? row.imgUrl
                : patient?.imgUrl ?? '',
            name: name,
            radius: 20 * scale,
          ),
          SizedBox(width: 14 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: style.copyWith(fontWeight: FontWeight.w600)),
                if (mrn.isNotEmpty && mrn != '0')
                  Text('MRN: $mrn', style: style),
                if (dob != null)
                  Text(
                    '${_dateFormat.format(dob)}${age == null ? '' : ' | ${age}y'}',
                    style: style,
                  ),
                if (diagnosis.isNotEmpty)
                  Text(diagnosis,
                      style: style.copyWith(fontWeight: FontWeight.w300)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
