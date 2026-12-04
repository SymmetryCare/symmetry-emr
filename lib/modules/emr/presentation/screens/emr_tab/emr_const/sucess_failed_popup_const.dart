import 'package:flutter/material.dart';

import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

// Result popups for the EMR tabs; all of them draw [StatusPopup] (green
// success, amber "please check", red error, blue info).

/// Success. Closes after 3 s.
class EMRSuccessPopup extends StatelessWidget {
  final String? title;
  final String? message;
  const EMRSuccessPopup({super.key, this.title, this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.success(
        message ?? 'Your changes have been saved.',
        title: (title == null || title == 'Success') ? null : title,
      );
}

/// A failure, or input to fix ("Please select a date") which shows as an
/// amber warning instead. Errors stay open until closed.
class EMRFailedPopup extends StatelessWidget {
  final String? title;
  final String? message;
  const EMRFailedPopup({super.key, this.title, this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.problem(
        message ?? '',
        title: (title == null || const {'Failed', 'Error', 'Failure'}.contains(title)) ? null : title,
      );
}

/// A feature that isn't ready yet.
class EMRUnderDevelopmentPopup extends StatelessWidget {
  final String? title;
  final String? message;
  const EMRUnderDevelopmentPopup({super.key, this.title, this.message});

  @override
  Widget build(BuildContext context) => StatusPopup(
        kind: StatusKind.info,
        title: title ?? 'Coming soon',
        message: message ?? 'This feature is still being built.',
        autoClose: Duration.zero,
      );
}
