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
    final rows = widget.rows.where((row) {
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
            SizedBox(
              width: math.min(329 * scale, constraints.maxWidth),
              child: TextField(
                controller: _search,
                onChanged: (_) => _filter(),
                style: TextStyle(color: _ink, fontSize: 11 * scale),
                decoration: InputDecoration(
                  hintText: 'Search',
                  hintStyle: TextStyle(color: _ink, fontSize: 10 * scale),
                  prefixIcon: Icon(Icons.search, size: 17 * scale, color: _ink),
                  prefixIconConstraints: BoxConstraints(minWidth: 38 * scale),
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
                  contentPadding: EdgeInsets.symmetric(vertical: 9 * scale),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                ),
              ),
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
                  _search.text.trim().isEmpty
                      ? 'No patients waiting for authorization.'
                      : 'No matching patients.',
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
                            _value(_status(row.status), scale),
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

  String _status(String raw) {
    final value = raw.trim().replaceAll('_', ' ');
    return value.isEmpty ? '' : value[0].toUpperCase() + value.substring(1);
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
