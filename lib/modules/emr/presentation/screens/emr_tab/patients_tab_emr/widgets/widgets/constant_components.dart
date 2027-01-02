import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';

// ── Shared enum ───────────────────────────────────────────────────────────────
enum NoteStatus { completed, pending }

// ── Status Badge ─────────────────────────────────────────────────────────────
class StatusBadgeEMR extends StatelessWidget {
  final NoteStatus status;

  /// Replaces "Pending" with a grey badge of this text (a Physician Order's
  /// "Draft" / "Submitted").
  final String? label;
  const StatusBadgeEMR({super.key, required this.status, this.label});

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = status == NoteStatus.completed;
    final custom = !isCompleted && label != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p8, vertical: 4),
      decoration: BoxDecoration(
        color: custom
            ? const Color(0xFFEDEDED)
            : isCompleted
                ? ColorManager.greenbg
                : ColorManager.redbgd,
        borderRadius: BorderRadius.circular(AppSize.s4),
      ),
      child: Text(
        custom ? label! : (isCompleted ? 'Completed' : 'Pending'),
        style: TextStyle(
          fontSize: FontSize.s11,
          fontWeight: FontWeight.w600,
          color: custom
              ? const Color(0xFF555555)
              : isCompleted
                  ? ColorManager.greenDark
                  : ColorManager.redDark,
        ),
      ),
    );
  }
}

// ── Physician Order Badge ─────────────────────────────────────────────────────
/// Where a Physician Order is with the physician: Sent for signature (amber),
/// Signed (green) or Rejected (red), with a tooltip saying what it means.
class PhysicianOrderBadgeEMR extends StatelessWidget {
  final String label;
  final String tooltip;
  final OrderBadgeTone tone;
  const PhysicianOrderBadgeEMR({super.key, required this.label, required this.tooltip, required this.tone});

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (tone) {
      OrderBadgeTone.waiting => (const Color(0xFFFFEDD5), const Color(0xFFB45309), Icons.hourglass_top),
      OrderBadgeTone.done => (ColorManager.greenbg, ColorManager.greenDark, Icons.check),
      OrderBadgeTone.rejected => (ColorManager.redbgd, ColorManager.redDark, Icons.close),
    };
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppPadding.p8, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppSize.s4)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(fontSize: FontSize.s11, fontWeight: FontWeight.w600, color: fg)),
            const SizedBox(width: AppSize.s4),
            Icon(icon, size: AppSize.s14, color: fg),
          ],
        ),
      ),
    );
  }
}

// ── QA Badge ──────────────────────────────────────────────────────────────────
/// QA badge from the form's QA state: green "QA ✓" once QA approved,
/// orange "QA Pending" while it waits on QA, nothing otherwise.
class QaStateBadgeEMR extends StatelessWidget {
  final QaState state;
  const QaStateBadgeEMR({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state == QaState.approved) {
      return const QaBadgeEMR(status: NoteStatus.completed);
    }
    if (state != QaState.pending) return const SizedBox.shrink();
    const Color fg = Color(0xFFB45309);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEDD5),
        borderRadius: BorderRadius.circular(AppSize.s4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QA Pending',
            style: TextStyle(
              fontSize: FontSize.s11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          SizedBox(width: AppSize.s4),
          Icon(Icons.hourglass_top, size: AppSize.s14, color: fg),
        ],
      ),
    );
  }
}

class QaBadgeEMR extends StatelessWidget {
  final NoteStatus status;
  const QaBadgeEMR({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = status == NoteStatus.completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p8, vertical: 4),
      decoration: BoxDecoration(
        color: isCompleted ? ColorManager.greenbg : ColorManager.redbg,
        borderRadius: BorderRadius.circular(AppSize.s4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QA',
            style: TextStyle(
              fontSize: FontSize.s11,
              fontWeight: FontWeight.w600,
              color: isCompleted ? ColorManager.greenDark : ColorManager.redDark,
            ),
          ),
          const SizedBox(width: AppSize.s4),
          Icon(Icons.check, size: AppSize.s16,
              color: isCompleted ? ColorManager.greenDark : ColorManager.redDark),
        ],
      ),
    );
  }
}

// ── Delete Button ─────────────────────────────────────────────────────────────
class DeleteButtonEMR extends StatelessWidget {
  final VoidCallback? onTap;
  final Color? color;

  /// The confirmation's title and question (default: deleting a form).
  final String title;
  final String message;
  const DeleteButtonEMR({
    super.key,
    this.onTap,
    this.color,
    this.title = 'Delete form',
    this.message = 'Are you sure you want to delete this form?',
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: title,
        message: message,
        confirmText: 'Yes',
        cancelText: 'No',
        danger: true,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (confirmed == true && context.mounted) onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _confirmDelete(context),
      child: Icon(Icons.delete_outline,
          size: AppSize.s20, color: color ?? ColorManager.redDark),
    );
  }
}

class NoteRowContentEMR extends StatelessWidget {
  final NoteStatus? status;
  final List<Widget> leadingBadges;
  final double badgeBodyGap;
  final EdgeInsets padding;
  final Widget child;
  final DeleteButtonEMR? deleteButton;

  /// Shown instead of the Pending / Completed badge of [status] when set.
  final Widget? statusBadge;

  /// Where the form is now (clinician, coder, QA, doctor, done), from the
  /// backend's current_step. Shown before the badges when set.
  final String? currentStep;

  const NoteRowContentEMR({
    super.key,
    required this.status,
    required this.padding,
    required this.child,
    this.leadingBadges = const [],
    this.badgeBodyGap = AppSize.s4,
    this.deleteButton,
    this.statusBadge,
    this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status case final noteStatus?)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (currentStep case final step?) ...[
                CurrentStepEMR(step: step),
                const SizedBox(width: AppSize.s6),
              ],
              ...leadingBadges,
              statusBadge ?? StatusBadgeEMR(status: noteStatus),
            ],
          ),
        Stack(
          children: [
            Padding(
              padding: padding.copyWith(
                top: padding.top + (status == null ? 0 : badgeBodyGap),
              ),
              child: child,
            ),
            if (deleteButton case final button?)
              Positioned(
                top: AppSize.s12,
                right: AppPadding.p18,
                child: button,
              ),
          ],
        ),
      ],
    );
  }
}

// ── Current step ─────────────────────────────────────────────────────────────
/// Where a form is now ("With coder", "With QA", "With doctor for signature",
/// "Completed" ...), as grey text before the note's badges.
class CurrentStepEMR extends StatelessWidget {
  final String step;
  const CurrentStepEMR({super.key, required this.step});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Current step',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.route_outlined, size: AppSize.s14, color: Colors.grey.shade600),
            const SizedBox(width: AppSize.s4),
            Text(step, style: TextStyle(fontSize: FontSize.s11, color: Colors.grey.shade700)),
          ],
        ),
      );
}

// ── AI Summary link ──────────────────────────────────────────────────────────
/// "AI Summary" in a note row. Always shown so the column lines up; when
/// [onTap] is null (note not submitted yet) it is greyed out and its tooltip
/// says why.
class AiSummaryLinkEMR extends StatelessWidget {
  final VoidCallback? onTap;
  const AiSummaryLinkEMR({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = enabled ? ColorManager.blueprime : Colors.grey.shade400;
    final label = Text(
      'AI Summary',
      style: TextStyle(
        fontSize:        FontSize.s12,
        fontWeight:      FontWeight.w500,
        color:           color,
        decoration:      enabled ? TextDecoration.underline : TextDecoration.none,
        decorationColor: color,
      ),
    );
    if (!enabled) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Tooltip(
          message: 'Available once the note is submitted',
          child: MouseRegion(cursor: SystemMouseCursors.forbidden, child: label),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: label),
      ),
    );
  }
}

// ── List View Container ───────────────────────────────────────────────────────
class ListViewContainerConstantEMR extends StatelessWidget {
  final Widget child;
  final double? paddingTop;
  final double? paddingBottom;
  final double? paddingLeft;
  final double? paddingRight;
  final double? marginRight;

  const ListViewContainerConstantEMR({super.key, required this.child,
    this.paddingTop,this.paddingBottom, this.paddingLeft, this.marginRight, this.paddingRight
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: AppSize.s8,right: marginRight ?? 0),
      padding: EdgeInsets.only(top: paddingTop ?? 0,bottom: paddingBottom ?? 0,
          left: paddingLeft ?? 0,right: paddingRight ?? 0,),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(6),
      ),
      child: child,
    );
  }
}

// ── Circle Avatar List View Data ──────────────────────────────────────────────
class CircleAvatarListViewData extends StatelessWidget {
  final String name;
  final String bgColor;
  final String abrivation;
   const CircleAvatarListViewData({super.key, required this.name, required this.bgColor, required this.abrivation});

  // Split on any whitespace and drop empty pieces, so "John  Doe" or a
  // trailing space can't index an empty string.
  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isNotEmpty ? parts[0][0].toUpperCase() : '?';
  }

  // Backend colours come as "RRGGBB" (with or without '#'); empty or
  // malformed values fall back to grey instead of throwing.
  Color get _badgeColor {
    final hex = bgColor.replaceAll('#', '').trim();
    final value = hex.length == 6 ? int.tryParse('FF$hex', radix: 16) : null;
    return value == null ? ColorManager.darkgrey : Color(value);
  }

  @override
  Widget build(BuildContext context) {
    // No assigned provider (row passes empty values) → no avatar, but keep
    // its size: rows get their height from it, and the delete icon (a
    // Positioned overlay) gets clipped on a shorter row.
    if (name.trim().isEmpty && abrivation.trim().isEmpty) {
      return const SizedBox(width: AppSize.s35, height: AppSize.s28);
    }
    return SizedBox(
      width: AppSize.s35,
      height: AppSize.s28,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: AppSize.s14,
            backgroundColor: const Color(0xFF4CAF50),
            child: Text(
              _initials,
              style: const TextStyle(
                fontSize: FontSize.s11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          if (abrivation.trim().isNotEmpty)
          Positioned(
            top: 15,
            bottom: -5,
            right: -5,
            child: Container(
              width: AppSize.s25,
              height: AppSize.s15,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _badgeColor,
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.circular(4),
              ),
                  child: Center(
  child: Text(
    abrivation,
    style: const TextStyle(
      fontSize: FontSize.s7,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  ),
),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Patient breadcrumb (Patients > {name} > {page}) ──────────────────────────
/// Breadcrumb used by the screens opened from the patient details header
/// (Alerts, Plan of Care…).
class PatientBreadcrumbEMR extends StatelessWidget {
  final String patientName;
  final String current;
  final VoidCallback onPatients;
  final VoidCallback onPatient;

  const PatientBreadcrumbEMR({
    super.key,
    required this.patientName,
    required this.current,
    required this.onPatients,
    required this.onPatient,
  });

  @override
  Widget build(BuildContext context) {
    TextStyle style(Color c) => TextStyle(
          fontSize: FontSize.s13,
          fontWeight: FontWeight.w600,
          color: c,
        );
    Widget link(String text, VoidCallback onTap) => MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Text(text, style: style(ColorManager.blueprime)),
          ),
        );
    Widget sep(Color c) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p6),
          child: Text('>', style: style(c)),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p12),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          link('Patients', onPatients),
          sep(ColorManager.blueprime),
          link(patientName, onPatient),
          sep(ColorManager.darkgrey),
          Text(current, style: style(ColorManager.darkgrey)),
        ],
      ),
    );
  }
}

/// "← Back" at the top of a screen opened from the patient header (Alerts,
/// Protocols): returns to the patient, looks like the patient screen's Back.
class PatientBackButtonEMR extends StatelessWidget {
  final VoidCallback onTap;
  const PatientBackButtonEMR({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppPadding.p8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_back,
                  size: IconSize.I22, color: ColorManager.mediumgrey),
              const SizedBox(width: AppSize.s15),
              Text(
                'Back',
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w600,
                  color: ColorManager.mediumgrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Care-team discipline tag (RN / PT / OT …) ────────────────────────────────
Color careTeamColorEMR(String tag) {
  switch (tag.toUpperCase()) {
    case 'RN':  return Colors.teal;
    case 'PT':  return Colors.orange;
    case 'OT':  return Colors.blue;
    case 'SLP': return Colors.purple;
    case 'HHA': return Colors.indigo;
    case 'MSW': return Colors.green;
    default:    return Colors.blueGrey;
  }
}

/// The small coloured discipline box shown under a patient's name.
class CareTeamTagEMR extends StatelessWidget {
  final String label;
  final Color? color;
  const CareTeamTagEMR(this.label, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
          color: color ?? careTeamColorEMR(label),
          borderRadius: BorderRadius.circular(3)),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: FontSize.s10,
              fontWeight: FontWeight.w600)),
    );
  }
}
