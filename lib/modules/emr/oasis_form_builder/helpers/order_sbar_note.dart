import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';

/// The medication part of a Physician Order's S-BAR, as the backend writes
/// it (medication-order-note.ts): this heading, one line per medication, then
/// "No drug interactions noted." or "Drug interactions noted:" with "- " lines.
const String kMedicationNoteHeading =
    'Medication changes for physician review and signature:';

/// The allergy part (allergy-order-note.ts, 6.2): "New allergy: ..." for one
/// new allergy, else this heading and a line each, then the interactions.
const String kAllergyNoteHeading =
    'Allergy changes for physician review and signature:';
const String kNewAllergyPrefix = 'New allergy:';

/// The recert part: an order started from the Recert/DC Decisions prompt
/// asks for a visit in the recert window (client call 22 Dec 2026, 1.1.5).
const String kRecertVisitNoteHeading = 'Recertification visit needed:';

/// The part for the other Plan of Care changes: this heading, then a line for
/// each change ("Safety Measures: added Fall precautions").
const String kPlanOfCareNoteHeading =
    'Plan of Care changes for physician review and signature:';

const String _noInteractions = 'No drug interactions noted.';
const String _interactionsHeading = 'Drug interactions noted:';

/// The parts of the S-BAR an order writes.
enum OrderNotePart { medication, allergy, recert, planOfCare }

bool _startsPart(OrderNotePart part, String line) => switch (part) {
      OrderNotePart.medication => line == kMedicationNoteHeading,
      OrderNotePart.allergy =>
        line == kAllergyNoteHeading || line.startsWith(kNewAllergyPrefix),
      OrderNotePart.recert => line == kRecertVisitNoteHeading,
      OrderNotePart.planOfCare => line == kPlanOfCareNoteHeading,
    };

/// [sbar] with its [part] replaced by [note]. The brief and anything typed
/// before or after it stay. Without that part, [note] is added at the end.
String withNotePart(String sbar, String note, OrderNotePart part) {
  final trimmedNote = note.trim();
  if (trimmedNote.isEmpty) return sbar;
  final lines = sbar.split('\n');
  final start = lines.indexWhere((l) => _startsPart(part, l.trim()));
  if (start < 0) {
    final before = sbar.trimRight();
    return before.isEmpty ? trimmedNote : '$before\n\n$trimmedNote';
  }
  var end = -1;
  for (var i = start; i < lines.length; i++) {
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
    // The next part begins: this one had no interactions line.
    if (i > start &&
        (l.isEmpty || OrderNotePart.values.any((p) => _startsPart(p, l)))) {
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

/// [sbar] with its medication part replaced by [note] (Edit Medications
/// from the order, 5.2.7).
String withMedicationNote(String sbar, String note) =>
    withNotePart(sbar, note, OrderNotePart.medication);

/// Writes [note] as [part] of the open Physician Order's S-BAR (the form on
/// screen). Returns false when the form has no S-BAR question.
bool applyOrderNote(FormBuilderProvider provider, String note, OrderNotePart part) {
  final wrapper = provider.getQuestionById(physicianOrderSbarQuestionId);
  final options = wrapper?.question.options;
  if (wrapper == null || options == null || options.isEmpty) return false;
  wrapper.setTextFieldValue(0, withNotePart(options[0].value, note, part));
  return true;
}

/// Writes [note] in the open Physician Order's S-BAR (Edit Medications).
bool applyOrderMedicationNote(FormBuilderProvider provider, String note) =>
    applyOrderNote(provider, note, OrderNotePart.medication);

/// Writes [note] in the open Physician Order's S-BAR (Edit Allergies, 6.4).
bool applyOrderAllergyNote(FormBuilderProvider provider, String note) =>
    applyOrderNote(provider, note, OrderNotePart.allergy);

/// Writes [note] in the open Physician Order's S-BAR (a Plan of Care section
/// changed from the order).
bool applyOrderPlanOfCareNote(FormBuilderProvider provider, String note) =>
    applyOrderNote(provider, note, OrderNotePart.planOfCare);

/// Notes waiting for a Physician Order that was just started and is about to
/// open, by its patientFormId (the recert prompt's "Physician Order").
final Map<int, ({String note, OrderNotePart part})> _queuedNotes = {};

/// Writes [note] as [part] of the S-BAR of order [patientFormId] when that
/// order opens (see [applyQueuedOrderNote]).
void queueOrderNote(int patientFormId, String note, OrderNotePart part) {
  if (patientFormId > 0 && note.trim().isNotEmpty) {
    _queuedNotes[patientFormId] = (note: note, part: part);
  }
}

/// Called when a section of order [patientFormId] has loaded: writes the
/// note queued for it into the S-BAR, once, if this section has the S-BAR.
/// It is an unsaved change, so the clinician reviews it and saves it like
/// anything typed. True when the note was written.
bool applyQueuedOrderNote(FormBuilderProvider provider, int patientFormId) {
  final queued = _queuedNotes[patientFormId];
  if (queued == null) return false;
  if (provider.getQuestionById(physicianOrderSbarQuestionId) == null) return false;
  // The answers as loaded, so the note counts as not saved yet.
  provider.markClean();
  if (!applyOrderNote(provider, queued.note, queued.part)) return false;
  _queuedNotes.remove(patientFormId);
  return true;
}
