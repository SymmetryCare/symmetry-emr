import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// The server failed in a way it did not explain.
class FourNotFourPopup extends StatelessWidget {
  const FourNotFourPopup({super.key});

  @override
  Widget build(BuildContext context) => const StatusPopup.error(
        'The server ran into a problem. Please try again in a few minutes.',
      );
}
