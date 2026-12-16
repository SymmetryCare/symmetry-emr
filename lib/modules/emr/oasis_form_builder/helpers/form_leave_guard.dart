import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Whether the open OASIS form may be left now (its Back button, or a tab
/// of the top menu). Asks "Leave this form?" (Stay / Leave) only when the
/// form can be edited and has answers changed since they were loaded or
/// last saved. A view-only form, or one with nothing changed, leaves at
/// once.
Future<bool> confirmLeaveForm(BuildContext context) async {
  if (FormReadOnly.of(context)) return true;
  FormBuilderProvider? formProvider;
  try {
    formProvider = Provider.of<FormBuilderProvider>(context, listen: false);
  } catch (_) {}
  // No form answers to look at (a screen without the form provider): ask,
  // as before, rather than risk losing answers.
  if (formProvider != null && !formProvider.hasUnsavedChanges) return true;
  final bool? leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => ConfirmPopup(
      title: 'Leave this form?',
      message: 'Answers you have not saved will be lost.',
      confirmText: 'Leave',
      cancelText: 'Stay',
      onConfirm: () => Navigator.of(dialogContext).pop(true),
      onCancel: () => Navigator.of(dialogContext).pop(false),
    ),
  );
  return leave ?? false;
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
