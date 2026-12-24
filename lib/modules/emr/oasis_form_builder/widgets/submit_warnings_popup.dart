import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// What the server says before Submit (GET /patient-form/:id/submit-warnings).
/// [warnings] may be submitted anyway; [blocking] ones (e.g. an OASIS M0080
/// that is not the clinician's discipline, guide §13) make Submit fail until
/// they are fixed.
class SubmitChecks {
  final List<String> warnings;
  final List<String> blocking;

  const SubmitChecks({this.warnings = const [], this.blocking = const []});

  static const none = SubmitChecks();

  /// From the endpoint's body; a server without `blocking` gives none.
  factory SubmitChecks.fromJson(dynamic body) {
    List<String> list(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];
    return body is Map ? SubmitChecks(warnings: list(body['warnings']), blocking: list(body['blocking'])) : none;
  }
}

/// Before Submit, the server's checks of the form. Something to fix first
/// (blocking): says what and returns false. Otherwise its warnings (client
/// meeting Dec 18, 7.4.4: HHA visits with no Home Health Aide Care Plan, or a
/// care plan with no HHA visits): "Go back" or "Submit anyway"; true to
/// submit. Nothing: true without asking.
Future<bool> confirmSubmitWarnings(
    BuildContext context, SubmitChecks checks) async {
  if (checks.blocking.isNotEmpty) {
    await showDialog<void>(
      context: context,
      builder: (_) => StatusPopup(
        kind: StatusKind.warning,
        title: 'Fix before you submit',
        message: 'This form can\'t be submitted yet.',
        items: checks.blocking,
        buttonText: 'Go back',
        autoClose: Duration.zero,
      ),
    );
    return false;
  }
  final warnings = checks.warnings;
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
