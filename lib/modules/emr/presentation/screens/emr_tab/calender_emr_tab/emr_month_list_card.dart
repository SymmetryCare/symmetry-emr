import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/waiting_for_signature.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

/// The visit-type accent colour (SOC, RECERT, PRN, ROC).
Color apptAccent(String type) {
  switch (type) {
    case 'SOC':    return const Color(0xFF00796B);
    case 'RECERT': return const Color(0xFFF9A825);
    case 'PRN':    return const Color(0xFF558B2F);
    case 'ROC':    return const Color(0xFFBF360C);
    default:       return Colors.grey;
  }
}

/// One visit of the Month view's day list: status bar, photo, name, the
/// discipline / type / status chips, date and time. Used by the Calendar
/// tab and the patient calendar popup.
class EmrMonthListCard extends StatefulWidget {
  final ClinicianCalendarVisitData visit;
  final VoidCallback? onTap;

  /// False hides the discipline chip (the clinician's own Calendar).
  final bool showDiscipline;
  const EmrMonthListCard({super.key, required this.visit, this.onTap, this.showDiscipline = true});

  @override
  State<EmrMonthListCard> createState() => _EmrMonthListCardState();
}

class _EmrMonthListCardState extends State<EmrMonthListCard> {
  String _fmt(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    return '$h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    final type = v.visitTypeName ?? '';
    final name = v.patientName ?? '';
    final look = emrStatusLook(emrVisitStatus(
        completed: v.isVisitCompleted == true, missed: v.isVisitMissed == true, onWay: v.onWay == true));
    final startDt = ClinicTime.parse(v.visiteDateTimeFrom);
    final endDt = ClinicTime.parse(v.visitDateTimeTo);
    final date = startDt == null
        ? '--'
        : '${startDt.month.toString().padLeft(2, '0')}/${startDt.day.toString().padLeft(2, '0')}/${startDt.year}';

    final timeText = startDt != null && endDt != null ? '${_fmt(startDt)} - ${_fmt(endDt)}' : '';
    final chips = Wrap(spacing: 5, runSpacing: 4, children: [
      if (widget.showDiscipline && (v.discipline ?? '').isNotEmpty) EmrChip(v.discipline!, emrDisciplineColor(v.disciplineColor), filled: true),
      if (type.isNotEmpty) EmrChip(type, apptAccent(type)),
      EmrChip(look.label, look.color),
    ]);

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: emrRowCardDecoration(),
        clipBehavior: Clip.antiAlias,
        // A narrow list (small window, popup side panel) puts the date and
        // time under the chips instead of in a column of their own.
        child: LayoutBuilder(builder: (context, box) {
          final compact = box.maxWidth < 330;
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 4, color: look.color),
              Padding(
                padding: EdgeInsets.all(compact ? 8 : 10),
                child: Center(
                    child: v.waitingForSignature
                        ? WaitingForSignatureIcon(radius: compact ? 16 : 20)
                        : EmrAvatar(url: v.patientImgUrl, name: name, radius: compact ? 16 : 20, color: look.color)),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(0, 10, compact ? 10 : 0, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(13, FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(v.primaryDiagnosis ?? '--',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
                      if ((v.distance ?? '').isNotEmpty)
                        Text(v.distance!,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
                      const SizedBox(height: 4),
                      chips,
                      if (compact) ...[
                        const SizedBox(height: 6),
                        Text(date, style: emrT(12, FontWeight.w600, EmrC.brand)),
                        if (timeText.isNotEmpty)
                          Text(timeText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: emrT(11.5, FontWeight.w500, EmrC.ink2)),
                      ],
                    ],
                  ),
                ),
              ),
              if (!compact)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(date, style: emrT(12, FontWeight.w600, EmrC.brand)),
                      const SizedBox(height: 6),
                      if (timeText.isNotEmpty) Text(timeText, style: emrT(11.5, FontWeight.w500, EmrC.ink2)),
                    ],
                  ),
                ),
            ]),
          );
        }),
      ),
    );
  }
}
