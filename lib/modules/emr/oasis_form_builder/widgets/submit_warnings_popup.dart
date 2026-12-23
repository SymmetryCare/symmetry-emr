import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Before Submit, the server's warnings about the form (client meeting
/// Dec 18, 7.4.4: HHA visits with no Home Health Aide Care Plan, or a care
/// plan with no HHA visits). "Go back" or "Submit anyway"; true to submit.
/// No warnings: true without asking.
Future<bool> confirmSubmitWarnings(
    BuildContext context, List<String> warnings) async {
  if (warnings.isEmpty) return true;
  final go = await showDialog<bool>(
    context: context,
    builder: (dialog) => ConfirmPopup(
      title: 'Before you submit',
      message: warnings.join('\n\n'),
      icon: Icons.warning_amber_rounded,
      confirmText: 'Submit anyway',
      cancelText: 'Go back',
      onConfirm: () => Navigator.of(dialog).pop(true),
      onCancel: () => Navigator.of(dialog).pop(false),
    ),
  );
  return go == true;
}
