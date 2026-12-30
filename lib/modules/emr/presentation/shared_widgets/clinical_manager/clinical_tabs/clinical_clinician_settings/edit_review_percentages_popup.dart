import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/review_percentages_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/review_percentages_data.dart';

/// "Edit Percentages" for one clinician. Returns true once saved.
class EditReviewPercentagesPopup extends StatefulWidget {
  const EditReviewPercentagesPopup({super.key, required this.clinician});

  final ClinicianReviewPercentages clinician;

  @override
  State<EditReviewPercentagesPopup> createState() =>
      _EditReviewPercentagesPopupState();
}

class _EditReviewPercentagesPopupState
    extends State<EditReviewPercentagesPopup> {
  late final Map<String, TextEditingController> _fields = {
    for (final key in reviewFormGroups.keys)
      key: TextEditingController(
          text: '${widget.clinician.percentages[key]}'),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  bool get _valid =>
      _fields.values.every((f) => parseReviewPercentage(f.text) != null);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await saveReviewPercentages(
      context,
      clinicianId: widget.clinician.clinicianId,
      percentages: {
        for (final e in _fields.entries)
          e.key: parseReviewPercentage(e.value.text)!,
      },
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: ColorManager.white,
        surfaceTintColor: Colors.transparent,
        title: Text('Edit Percentages - ${widget.clinician.name}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final group in reviewFormGroups.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(group.value,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            key: ValueKey('percentage-${group.key}'),
                            controller: _fields[group.key],
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              isDense: true,
                              suffixText: '%',
                              border: const OutlineInputBorder(),
                              errorText: parseReviewPercentage(
                                          _fields[group.key]!.text) ==
                                      null
                                  ? '0 to 100'
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_error!,
                        style: TextStyle(
                            fontSize: 12, color: ColorManager.red)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: ColorManager.blueprime),
            onPressed: _saving || !_valid ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save'),
          ),
        ],
      );
}
