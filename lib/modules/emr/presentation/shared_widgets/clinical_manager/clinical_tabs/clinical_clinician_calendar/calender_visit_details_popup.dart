import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_calender_data.dart';

class VisitDetailPopup extends StatelessWidget {
  final ClinicianCalendarVisitData visit;

  const VisitDetailPopup({required this.visit});

  String _initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour == 0 ? 12 : dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour < 12 ? ' AM' : ' PM';
    return '$h:$m$suffix';
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/${m}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final clinicianName = visit.clinician?.name ?? 'Unassigned';
    final patient =
    visit.patientName.isNotEmpty ? visit.patientName : 'Unknown';
    final startDt =
        ClinicTime.parse(visit.visiteDateTimeFrom) ?? DateTime.now();
    final endDt =
        ClinicTime.parse(visit.visitDateTimeTo) ?? DateTime.now();

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 322,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ────────────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                  vertical: AppPadding.p2, horizontal: AppPadding.p16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Visit detail',
                    style: PopupBlueBarText.customTextStyle(context),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close,
                      color: ColorManager.white,
                    ),
                  ),
                ],
              ),
            ),

            // ── Body ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PersonRow(
                    initials: _initials(clinicianName),
                    label: 'Clinician name:',
                    name: clinicianName,
                    color: const Color(0xFFE3F0FF),
                    textColor: const Color(0xFF185FA5),
                  ),
                  const SizedBox(height: 12),
                  _PersonRow(
                    initials: _initials(patient),
                    label: 'Patient name:',
                    name: patient,
                    color: const Color(0xFFE6F4EC),
                    textColor: const Color(0xFF3B6D11),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MetaCell(
                          label: 'Visit type:', value: visit.visitTypeName),
                      _MetaCell(
                          label: 'Visit date:',
                          value: _formatDate(startDt)),
                      _MetaCell(
                        label: 'Visit time:',
                        value:
                        '${_formatTime(startDt)}-${_formatTime(endDt)}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  final String initials;
  final String label;
  final String name;
  final Color color;
  final Color textColor;

  const _PersonRow({
    required this.initials,
    required this.label,
    required this.name,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Center(
            child: Text(initials,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textColor)),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: Color(0xFF888888))),
            const SizedBox(height: 6),
            Text(name,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF333333))),
          ],
        ),
      ],
    );
  }
}

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;

  const _MetaCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 11, color: Color(0xFF888888))),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF333333))),
        ],
      ),
    );
  }
}