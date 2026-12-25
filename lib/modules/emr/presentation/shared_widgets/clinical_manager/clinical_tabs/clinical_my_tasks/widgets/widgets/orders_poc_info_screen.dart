import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/slider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';

class OrderInfoSliderPanel extends StatelessWidget {
  final Map<String, String>? item;
  final VoidCallback onClose;

  const OrderInfoSliderPanel({
    super.key,
    required this.item,
    required this.onClose,
  });

  String _safeInitials(String? name) {
    if (name == null || name.trim().isEmpty || name == '-') return '--';
    return name
        .trim()
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();
  }

  // Shared "is this name usable" check, same rule used in
  // TasksOrdersScreen / TasksPocScreen for patient.name / clinician.name.
  // ✅ CHANGED — also treats a literal "-" (the placeholder value
  // TasksPocScreen sends when clinician is null/unknown) as unusable,
  // not just empty string or "unknown". Without this, the panel still
  // rendered the avatar + badge + chat icon row with "-" as the name.
  bool _isUnknownName(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ||
        trimmed.toLowerCase() == 'unknown' ||
        trimmed == '-';
  }

  String _formatLogDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso);
      const months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return '-';
    }
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt     = DateTime.parse(iso).toLocal();
      final hour   = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final min    = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$min $period';
    } catch (_) {
      return '-';
    }
  }

  Color _parseColor(String hex) {
    try {
      final cleaned = hex.replaceAll('#', '');
      return Color(int.parse('FF$cleaned', radix: 16));
    } catch (_) {
      return const Color(0xFFC5E1A5);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: Container(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p16, vertical: AppPadding.p12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Form Details',
                    style: TextStyle(
                      color:      ColorManager.darkgrey,
                      fontSize:   FontSize.s14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  InkWell(
                    onTap: onClose,
                    child: Icon(Icons.close,
                        color: ColorManager.grey, size: AppSize.s20),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
            const SizedBox(height: 10),

            // ── Body ────────────────────────────────────────────────
            if (item == null)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppPadding.p16),
                  child: _buildBody(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final clinicianName   = item!['clinician']       ?? '-';
    final clinicianImgUrl = item!['clinicianImgUrl'] ?? '';
    final clinicianAbbr   = item!['clinicianAbbr']   ?? '--';
    final clinicianColor  = item!['clinicianColor']  ?? '#C5E1A5';
    final patientName     = item!['patient']         ?? '-';
    final patientInitials = _safeInitials(patientName);
    final diagnosisName   = item!['diagnosis']       ?? '-';
    final formType        = item!['formType']        ?? '-';

    // Resolved once, reused by both name blocks below.
    final bool isPatientUnknown   = _isUnknownName(patientName);
    final bool isClinicianUnknown = _isUnknownName(clinicianName);

    // ── Status history entries ─────────────────────────────────
    final List<Map<String, String>> historyEntries = [];
    int i = 0;
    while (item!.containsKey('statusHistory_${i}_at')) {
      historyEntries.add({
        'from': item!['statusHistory_${i}_from'] ?? '',
        'to':   item!['statusHistory_${i}_to']   ?? '',
        'by':   item!['statusHistory_${i}_by']   ?? '',
        'at':   item!['statusHistory_${i}_at']   ?? '',
      });
      i++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Patient Name / Form Type ───────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Patient Name (left) ──────────────────────────
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Patient Name:',
                    style: TextStyle(
                      fontSize:   FontSize.s11,
                      fontWeight: FontWeight.w600,
                      color:      ColorManager.grey,
                    ),
                  ),
                  const SizedBox(height: AppSize.s8),
                  // When patient name is empty/'unknown'/'-', show a
                  // plain "-" instead of the avatar + name row — same
                  // convention used in TasksOrdersScreen/TasksPocScreen.
                  isPatientUnknown
                      ? Text("-", style: TextStyle(
                    fontSize: FontSize.s12,
                    color:    ColorManager.darkgrey,
                  ))
                      : Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius:          AppSize.s18,
                        backgroundColor: Colors.orange.shade100,
                        child: Text(
                          patientInitials,
                          style: TextStyle(
                            color:      Colors.orange.shade800,
                            fontWeight: FontWeight.bold,
                            fontSize:   FontSize.s11,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSize.s8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              patientName,
                              maxLines: 3,
                              style: TextStyle(
                                fontSize:   FontSize.s12,
                                fontWeight: FontWeight.w600,
                                color:      ColorManager.darkgrey,
                              ),
                            ),
                            const SizedBox(height: AppSize.s3,),
                            Text(
                              diagnosisName,
                              maxLines: 3,
                              style: TextStyle(
                                fontSize: FontSize.s11,
                                color:    ColorManager.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSize.s12),
            // ── Form Type (right) ──────────────────────────
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form Type:',
                    style: TextStyle(
                      fontSize:   FontSize.s11,
                      fontWeight: FontWeight.w600,
                      color:      ColorManager.grey,
                    ),
                  ),
                  const SizedBox(height: AppSize.s8),
                  Text(
                    formType,
                    maxLines: 5,
                    style: TextStyle(
                      fontSize:   FontSize.s12,
                      fontWeight: FontWeight.w600,
                      color:      ColorManager.darkgrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSize.s16),

        // ── Clinician Name ─────────────────────────────────────
        Text(
          'Clinician Name:',
          style: TextStyle(
            fontSize:   FontSize.s11,
            fontWeight: FontWeight.w600,
            color:      ColorManager.grey,
          ),
        ),
        const SizedBox(height: AppSize.s8),
        // When clinician name is empty/'unknown'/'-', show a plain "-"
        // instead of the avatar + badge + name row. This panel never
        // uses clinician.staffId to open a popup (unlike TasksPocScreen's
        // Clinician Info column), so there's no tap-with-bad-id risk to
        // guard against here — this is a pure display block.
        isClinicianUnknown
            ? Text("-", style: TextStyle(
          fontSize: FontSize.s12,
          color:    ColorManager.darkgrey,
        ))
            : Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipOval(
                  child: clinicianImgUrl.isNotEmpty
                      ? Image.network(
                    clinicianImgUrl,
                    height: 44,
                    width:  44,
                    fit:    BoxFit.cover,
                    errorBuilder: (_, __, ___) => CircleAvatar(
                      radius:          22,
                      backgroundColor: Colors.transparent,
                      child: Image.asset('images/profilepic.png'),
                    ),
                  )
                      : CircleAvatar(
                    radius:          22,
                    backgroundColor: Colors.transparent,
                    child: Image.asset('images/profilepic.png'),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right:  -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color:        _parseColor(clinicianColor),
                      borderRadius: BorderRadius.circular(3),
                      border:       Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      clinicianAbbr,
                      style: const TextStyle(
                        fontSize:   7,
                        fontWeight: FontWeight.w700,
                        color:      Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSize.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    clinicianName,
                    style: TextStyle(
                      fontSize:   FontSize.s12,
                      fontWeight: FontWeight.w600,
                      color:      ColorManager.darkgrey,
                    ),
                  ),
                  Image.asset(
                    'images/emr_clinician/patient_chat.png',
                    height: 25,
                    width: 20,
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSize.s20),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
        const SizedBox(height: AppSize.s12),

        // ── Logs ──────────────────────────────────────────────
        Text(
          'Logs',
          style: TextStyle(
            fontSize:   FontSize.s12,
            fontWeight: FontWeight.w700,
            color:      ColorManager.darkgrey,
          ),
        ),
        const SizedBox(height: AppSize.s12),

        if (historyEntries.isEmpty)
          Text(
              'No logs available!',
              style: TextStyle(
                fontSize: FontSize.s13,
                fontWeight: FontWeight.w600,
                color: ColorManager.mediumgrey,
                decoration: TextDecoration.none,
              )
          )
        else
          ...historyEntries.map((entry) {
            final byInitials = _safeInitials(entry['by']);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatLogDate(entry['at']),
                  style: TextStyle(
                    fontSize:   FontSize.s11,
                    fontWeight: FontWeight.w600,
                    color:      ColorManager.grey,
                  ),
                ),
                const SizedBox(height: AppSize.s12),
                _LogEntry(
                  initials:    byInitials,
                  avatarColor: const Color(0xFFE0E0E0),
                  message:
                  '${entry['by']} changed status from ${entry['from']} to ${entry['to']}.',
                  time: _formatTime(entry['at']),
                ),
                const SizedBox(height: AppSize.s12),
              ],
            );
          }).toList(),
      ],
    );
  }
}

// ── Log Entry ──────────────────────────────────────────────────────────────────
class _LogEntry extends StatelessWidget {
  final String initials;
  final Color  avatarColor;
  final String message;
  final String time;

  const _LogEntry({
    required this.initials,
    required this.avatarColor,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius:          AppSize.s16,
          backgroundColor: avatarColor,
          child: Text(
            initials,
            style: TextStyle(
              fontSize:   FontSize.s10,
              fontWeight: FontWeight.w700,
              color:      ColorManager.grey,
            ),
          ),
        ),
        const SizedBox(width: AppSize.s10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  color:    ColorManager.darkgrey,
                  height:   1.4,
                ),
              ),
              const SizedBox(height: AppSize.s4),
              Text(
                time,
                style: TextStyle(
                  fontSize: FontSize.s10,
                  color:    ColorManager.grey,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}