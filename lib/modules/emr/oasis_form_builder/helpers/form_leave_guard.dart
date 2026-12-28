import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Whether the open OASIS form may be left now (its Back button, Cancel
/// under the form, or a tab of the top menu). An editable form always asks
/// "You're about to leave this form. Are you sure?" (Stay / Leave), also
/// when everything is saved; answers changed and not saved add a warning
/// that they will be lost. A view-only form leaves at once.
Future<bool> confirmLeaveForm(BuildContext context) async {
  if (FormReadOnly.of(context)) return true;
  // Task 4.1: the last edits are saved first; the popup still asks.
  await flushUnsavedAnswers(context);
  if (!context.mounted) return false;
  final bool? leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => ConfirmPopup(
      title: 'Leave this form?',
      message: _hasUnsavedAnswers(context)
          ? "You're about to leave this form. Are you sure?\n"
              'Answers you have not saved will be lost.'
          : "You're about to leave this form. Are you sure?",
      confirmText: 'Leave',
      cancelText: 'Stay',
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return leave ?? false;
}

/// Whether the open page (section) may be left for another page of the same
/// form (Previous page / Next page). Asks only when the page has answers
/// changed and not saved; otherwise moves at once.
Future<bool> confirmLeavePage(BuildContext context) async {
  if (FormReadOnly.of(context) || !_hasUnsavedAnswers(context)) return true;
  // Task 4.1: saved first, so the page is left without asking.
  if (await flushUnsavedAnswers(context)) return true;
  if (!context.mounted) return false;
  final bool? leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => ConfirmPopup(
      title: 'Leave this page?',
      message: 'Answers you have not saved on this page will be lost.',
      confirmText: 'Leave',
      cancelText: 'Stay',
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return leave ?? false;
}

/// Saves the open form's unsaved answers now (autosave); true when nothing
/// is left unsaved. False when there is no form, or the save failed.
Future<bool> flushUnsavedAnswers(BuildContext context) async {
  FormBuilderProvider provider;
  try {
    provider = Provider.of<FormBuilderProvider>(context, listen: false);
  } catch (_) {
    return false;
  }
  if (!provider.hasUnsavedChanges) return true;
  final flush = provider.flushPending;
  if (flush == null) return false;
  try {
    return await flush();
  } catch (_) {
    return false;
  }
}

bool _hasUnsavedAnswers(BuildContext context) {
  try {
    return Provider.of<FormBuilderProvider>(context, listen: false).hasUnsavedChanges;
  } catch (_) {
    return false;
  }
}

/// Put around the form's body: the first touch remembers the answers as
/// loaded, so [confirmLeaveForm] can tell later whether any changed. Taken
/// on the pointer down, before that tap changes anything.
class FormEditWatcher extends StatelessWidget {
  const FormEditWatcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          try {
            Provider.of<FormBuilderProvider>(context, listen: false).markCleanIfStale();
          } catch (_) {}
        },
        child: child,
      );
}
