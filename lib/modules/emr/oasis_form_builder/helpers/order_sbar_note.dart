import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';

/// The medication part of a Physician Order's S-BAR, as the backend writes
/// it (medication-order-note.ts): this heading, one line per medication, then
/// "No drug interactions noted." or "Drug interactions noted:" with "- " lines.
const String kMedicationNoteHeading =
    'Medication changes for physician review and signature:';
const String _noInteractions = 'No drug interactions noted.';
const String _interactionsHeading = 'Drug interactions noted:';

/// [sbar] with its medication part replaced by [note] (Edit Medications
/// from the order, 5.2.7). The brief and anything typed before or after it
/// stay. Without a medication part, [note] is added at the end.
String withMedicationNote(String sbar, String note) {
  final trimmedNote = note.trim();
  if (trimmedNote.isEmpty) return sbar;
  final lines = sbar.split('\n');
  final start = lines.indexWhere((l) => l.trim() == kMedicationNoteHeading);
  if (start < 0) {
    final before = sbar.trimRight();
    return before.isEmpty ? trimmedNote : '$before\n\n$trimmedNote';
  }
  var end = -1;
  for (var i = start + 1; i < lines.length; i++) {
    final l = lines[i].trim();
    if (l == _noInteractions) {
      end = i;
      break;
    }
    if (l == _interactionsHeading) {
      end = i;
      while (end + 1 < lines.length && lines[end + 1].trimLeft().startsWith('- ')) {
        end++;
      }
      break;
    }
  }
  if (end < 0) {
    // An older part without the interactions: its lines up to a blank line.
    end = start;
    while (end + 1 < lines.length && lines[end + 1].trim().isNotEmpty) {
      end++;
    }
  }
  return [
    ...lines.sublist(0, start),
    ...trimmedNote.split('\n'),
    ...lines.sublist(end + 1),
  ].join('\n');
}

/// Writes [note] in the open Physician Order's S-BAR (the form on screen).
/// Returns false when the form has no S-BAR question.
bool applyOrderMedicationNote(FormBuilderProvider provider, String note) {
  final wrapper = provider.getQuestionById(physicianOrderSbarQuestionId);
  final options = wrapper?.question.options;
  if (wrapper == null || options == null || options.isEmpty) return false;
  wrapper.setTextFieldValue(0, withMedicationNote(options[0].value, note));
  return true;
}
