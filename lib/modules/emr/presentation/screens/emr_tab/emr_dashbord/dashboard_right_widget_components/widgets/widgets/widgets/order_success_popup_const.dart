import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

void showOrderSuccessDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => const OrderSuccessDialog(),
  );
}

/// Shown after a supply order is created (Dashboard ▸ Order Supply).
class OrderSuccessDialog extends StatelessWidget {
  const OrderSuccessDialog({super.key});

  @override
  Widget build(BuildContext context) => const StatusPopup(
        kind: StatusKind.success,
        title: 'Order placed',
        message: 'Your supply order has been created.',
        buttonText: 'Continue',
      );
}
