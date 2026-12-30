import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';

/// Asks what the clinician has to correct. Returns the note, or null when
/// cancelled.
Future<String?> showCoderSendBackDialog(BuildContext context) =>
    showDialog<String>(
        context: context, builder: (_) => const _CoderSendBackDialog());

class _CoderSendBackDialog extends StatefulWidget {
  const _CoderSendBackDialog();

  @override
  State<_CoderSendBackDialog> createState() => _CoderSendBackDialogState();
}

class _CoderSendBackDialogState extends State<_CoderSendBackDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: ColorManager.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Send back to clinician',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: _note,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'What needs to be corrected?',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _note,
            builder: (context, value, _) {
              final note = value.text.trim();
              return FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: ColorManager.blueprime),
                onPressed:
                    note.isEmpty ? null : () => Navigator.pop(context, note),
                child: const Text('Send back'),
              );
            },
          ),
        ],
      );
}
