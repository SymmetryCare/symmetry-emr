/// Result popups used across EMR.
///
/// These keep their old names and constructors so the call sites did not
/// change, but all of them now draw [StatusPopup] (status_popup.dart): one
/// design, colour by outcome (green success, amber "please check", red
/// error), tidied wording, and developer-only server text replaced with a
/// plain sentence.
import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

export 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart'
    show StatusPopup, StatusKind, ConfirmPopup;

/// "Saved" with no message of its own.
class CCSuccessPopup extends StatelessWidget {
  const CCSuccessPopup({super.key});

  @override
  Widget build(BuildContext context) =>
      const StatusPopup.success('Your changes have been saved.', title: 'Saved');
}

class EditSuccessPopup extends StatelessWidget {
  final String message;
  const EditSuccessPopup({super.key, required this.message});

  @override
  Widget build(BuildContext context) =>
      StatusPopup.success(message.trim().isEmpty ? 'Your changes have been saved.' : message);
}

/// A step that must come first, e.g. "Select county first."
class VendorSelectNoti extends StatelessWidget {
  final String message;
  const VendorSelectNoti({super.key, required this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.warning(message);
}

class AddSuccessPopup extends StatelessWidget {
  final String message;
  final String? title;
  const AddSuccessPopup({super.key, this.title, required this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.success(message, title: title);
}

class CountySuccessPopup extends StatelessWidget {
  final String message;
  const CountySuccessPopup({super.key, required this.message});

  @override
  Widget build(BuildContext context) =>
      StatusPopup.success(message.trim().isEmpty ? 'Your changes have been saved.' : message);
}

/// Used for both input problems ("Please select…") and failures; the first
/// shows as an amber warning, the second as a red error.
class AddErrorPopup extends StatelessWidget {
  final String message;
  const AddErrorPopup({super.key, required this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.problem(message);
}

/// A save/add call that failed. Always red.
class AddFailePopup extends StatelessWidget {
  final String message;
  const AddFailePopup({super.key, required this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.error(message, title: "Couldn't save");
}

// ignore: camel_case_types
class offerSuccessPopup extends StatelessWidget {
  final String message;
  const offerSuccessPopup({super.key, required this.message});

  @override
  Widget build(BuildContext context) => StatusPopup.success(message);
}
