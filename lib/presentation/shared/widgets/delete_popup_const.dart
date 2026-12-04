/// "Are you sure?" popups used across EMR.
///
/// Same names and constructors as before; all of them now draw
/// [ConfirmPopup] (status_popup.dart). A delete/remove is red; any other
/// action (Archive, Move, Yes…) is amber with a blue button.
import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

bool _isDestructive(String? btnText, String title) {
  final s = '${btnText ?? 'delete'} $title'.toLowerCase();
  return RegExp(r'\b(delet|remov|discard|revok|terminat)').hasMatch(s) || _isLogout(btnText, title);
}

bool _isLogout(String? btnText, String title) =>
    RegExp(r'\blog\s?out\b', caseSensitive: false).hasMatch('${btnText ?? ''} $title');

String _sentence(String s) {
  final t = s.trim();
  if (t.isEmpty) return t;
  if (RegExp(r'[.!?]$').hasMatch(t)) return t;
  final question = RegExp(r'^(do|does|are|is|would|should|will|can|shall|want)\b', caseSensitive: false);
  return question.hasMatch(t) ? '$t?' : '$t.';
}

class DeletePopup extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final bool? loadingDuration;
  final String title;
  final String? text;
  final String? btnText;
  const DeletePopup({
    super.key,
    required this.onCancel,
    this.text,
    this.btnText,
    required this.onDelete,
    this.loadingDuration,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final danger = _isDestructive(btnText, title);
    final logout = _isLogout(btnText, title);
    if (logout) {
      return ConfirmPopup(
        title: 'Log out?',
        message: 'You will need to sign in again to use EMR.',
        confirmText: 'Log out',
        icon: Icons.logout_rounded,
        onConfirm: onDelete,
        onCancel: onCancel,
        danger: true,
        loading: loadingDuration == true,
      );
    }
    return ConfirmPopup(
      title: title,
      message: _sentence(text ??
          (danger
              ? 'Are you sure you want to delete this? This cannot be undone.'
              : 'Are you sure you want to continue?')),
      confirmText: btnText ?? 'Delete',
      onConfirm: onDelete,
      onCancel: onCancel,
      danger: danger,
      loading: loadingDuration == true,
    );
  }
}

/// Explains why something can't be deleted. One OK button.
class NotAllowDeletePopup extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final bool? loadingDuration;
  final String title;
  const NotAllowDeletePopup({
    super.key,
    required this.onCancel,
    required this.onDelete,
    this.loadingDuration,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmPopup(
      title: title,
      message: "This county can't be deleted because it is still in use.",
      confirmText: 'OK',
      onConfirm: onDelete,
      onCancel: onCancel,
      showCancel: false,
      icon: Icons.block_rounded,
      loading: loadingDuration == true,
    );
  }
}

/// A confirm with two actions, e.g. "Save as draft" / "Submit".
class ConfirmOasisFormPopup extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback onClickBtn2;
  final bool? loadingDuration;
  final String title;
  final String? text;
  final String? btnText;
  final String? btnText2;
  const ConfirmOasisFormPopup({
    super.key,
    required this.onCancel,
    this.text,
    this.btnText,
    required this.onDelete,
    this.loadingDuration,
    required this.title,
    this.btnText2,
    required this.onClickBtn2,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmPopup(
      title: title,
      message: _sentence(text ?? 'Are you sure you want to continue?'),
      secondaryText: btnText ?? 'Delete',
      onSecondary: onDelete,
      confirmText: btnText2 ?? 'Delete',
      onConfirm: onClickBtn2,
      onCancel: onCancel,
      loading: loadingDuration == true,
    );
  }
}

/// Something needs the user's attention before going on.
class ActionNeededPopup extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final bool? loadingDuration;
  final String title;
  final String? text;
  final String? btnText;
  const ActionNeededPopup({
    super.key,
    required this.onCancel,
    this.text,
    this.btnText,
    required this.onDelete,
    this.loadingDuration,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmPopup(
      title: title,
      message: _sentence(text ?? 'Are you sure you want to continue?'),
      confirmText: btnText ?? 'Yes',
      onConfirm: onDelete,
      onCancel: onCancel,
      icon: Icons.priority_high_rounded,
      loading: loadingDuration == true,
    );
  }
}

/// Leaving a form with unsaved changes.
class FormChangePopup extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final bool? loadingDuration;
  final String title;
  final String? text;
  final String? btnText;
  const FormChangePopup({
    super.key,
    required this.onCancel,
    this.text,
    this.btnText,
    required this.onDelete,
    this.loadingDuration,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return ConfirmPopup(
      title: title,
      message: _sentence(text ?? 'You have unsaved changes. Leave without saving?'),
      confirmText: btnText ?? 'Yes',
      onConfirm: onDelete,
      onCancel: onCancel,
      icon: Icons.edit_note_rounded,
      loading: loadingDuration == true,
    );
  }
}
