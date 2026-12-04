import 'package:flutter/material.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// "Deleted" confirmation; closes by itself.
class DeleteSuccessPopup extends StatelessWidget {
  const DeleteSuccessPopup({super.key});

  @override
  Widget build(BuildContext context) => const StatusPopup(
        kind: StatusKind.success,
        title: 'Deleted',
        message: 'The item has been deleted.',
        autoClose: Duration(seconds: 2),
      );
}
