import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

// ── Shared enum ───────────────────────────────────────────────────────────────
enum NoteStatus { completed, pending }

// ── Status Badge ─────────────────────────────────────────────────────────────
class StatusBadgeEMR extends StatelessWidget {
  final NoteStatus status;
  const StatusBadgeEMR({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final bool isCompleted = status == NoteStatus.completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p8, vertical: 4),
      decoration: BoxDecoration(
        color: isCompleted ? ColorManager.greenbg : ColorManager.redbgd,
        borderRadius: BorderRadius.circular(AppSize.s4),
      ),
      child: Text(
        isCompleted ? 'Completed' : 'Pending',
        style: TextStyle(
          fontSize: FontSize.s11,
          fontWeight: FontWeight.w600,
          color: isCompleted ? ColorManager.greenDark : ColorManager.redDark,
        ),
      ),
    );
  }
}

// ── QA Badge ──────────────────────────────────────────────────────────────────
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
  const DeleteButtonEMR({super.key, this.onTap, this.color});

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Delete form',
        message: 'Are you sure you want to delete this form?',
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

  const NoteRowContentEMR({
    super.key,
    required this.status,
    required this.padding,
    required this.child,
    this.leadingBadges = const [],
    this.badgeBodyGap = AppSize.s4,
    this.deleteButton,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status case final noteStatus?)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [...leadingBadges, StatusBadgeEMR(status: noteStatus)],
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

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }


  @override
  Widget build(BuildContext context) {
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
          Positioned(
            top: 15,
            bottom: -5,
            right: -5,
            child: Container(
              width: AppSize.s25,
              height: AppSize.s15,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Color(int.parse('0xFF$bgColor')),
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
