import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// A failure the user must acknowledge.
class FailedPopup extends StatelessWidget {
  final String text;
  const FailedPopup({super.key, required this.text});

  @override
  Widget build(BuildContext context) => StatusPopup.problem(text);
}
