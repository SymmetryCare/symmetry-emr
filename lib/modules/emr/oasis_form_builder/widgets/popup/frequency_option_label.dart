import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';

import 'frequency_calendar_rules.dart';

/// Finds out whether the patient of the "Edit Frequencies" option already has
/// a frequency, so the option can read "Add Frequency" until then (see
/// [frequencyOptionLabel]). Only the words on screen change: the saved label
/// stays "Edit Frequencies".
class FrequencyOptionLabel extends StatefulWidget {
  const FrequencyOptionLabel({
    super.key,
    required this.patientFormId,
    required this.label,
    required this.detail,
    required this.builder,
  });

  final int patientFormId;

  /// The option's saved label and detail.
  final String label;
  final String detail;

  final Widget Function(String label) builder;

  /// Replaced in tests.
  @visibleForTesting
  static Future<bool?> Function(BuildContext context, int patientFormId) load =
      patientHasFrequency;

  /// The last answer per patient form, shown while a new one loads.
  @visibleForTesting
  static final Map<int, bool> lastKnown = {};

  @override
  State<FrequencyOptionLabel> createState() => _FrequencyOptionLabelState();
}

class _FrequencyOptionLabelState extends State<FrequencyOptionLabel> {
  bool? _hasFrequency;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(FrequencyOptionLabel old) {
    super.didUpdateWidget(old);
    if (old.patientFormId != widget.patientFormId) _load();
  }

  Future<void> _load() async {
    final id = widget.patientFormId;
    _hasFrequency = FrequencyOptionLabel.lastKnown[id];
    final has = await FrequencyOptionLabel.load(context, id);
    if (has == null) return;
    FrequencyOptionLabel.lastKnown[id] = has;
    if (mounted && id == widget.patientFormId && has != _hasFrequency) {
      setState(() => _hasFrequency = has);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(frequencyOptionLabel(
      widget.label,
      hasFrequency: _hasFrequency,
      detail: widget.detail));
}

/// Whether the form's patient has a frequency on the Plan of Care; null when
/// that can't be loaded.
Future<bool?> patientHasFrequency(BuildContext context, int patientFormId) async {
  try {
    final form =
        await getPatientFormByPatientID(context, patientFormId: patientFormId);
    if (form.patientId <= 0 || !context.mounted) return null;
    return (await getPocFrequencies(context, form.patientId)).hasAny;
  } catch (_) {
    return null;
  }
}
