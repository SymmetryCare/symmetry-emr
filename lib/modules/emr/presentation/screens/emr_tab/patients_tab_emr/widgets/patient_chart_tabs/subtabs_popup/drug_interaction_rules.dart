// Pure rules of the Drug Interactions popup (no widgets, no API), so they can
// be tested on the VM. Backend: GET /patient-medications/interactions.
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';

/// Said under the list while there is no drug database: what the check covers.
const String kInteractionScope =
    'Checks the active medications for duplicate therapy (same ingredient or '
    'drug class) and the recorded allergies. It is not a drug-drug '
    'interaction check.';

const String kNoInteractions = 'No duplicate therapy or allergy matches found.';

/// Said under the list once a drug database is used.
const String kInteractionCaution =
    'No alert does not mean there is no medication issue. Review the '
    'medications with clinical judgment.';

/// The headings of the popup, most serious first.
enum InteractionGroup {
  contraindicated('Contraindicated'),
  severe('Severe'),
  allergy('Allergy'),
  duplicate('Duplicate Therapy'),

  /// No severity, or one the app does not know: never hidden, never last.
  other('Other Interactions'),
  moderate('Moderate'),
  minor('Minor');

  const InteractionGroup(this.label);
  final String label;
}

InteractionGroup interactionGroupOf(PocInteraction i) {
  final type = i.type.trim().toLowerCase();
  if (type == 'allergy') return InteractionGroup.allergy;
  if (type.startsWith('duplicate')) return InteractionGroup.duplicate;
  return switch (i.severity.trim().toLowerCase()) {
    'contraindicated' => InteractionGroup.contraindicated,
    'severe' || 'major' => InteractionGroup.severe,
    'moderate' => InteractionGroup.moderate,
    'minor' => InteractionGroup.minor,
    _ => InteractionGroup.other,
  };
}

/// The interactions under their headings, in the order they are shown.
Map<InteractionGroup, List<PocInteraction>> groupInteractions(List<PocInteraction> found) => {
      for (final g in InteractionGroup.values)
        if (found.any((i) => interactionGroupOf(i) == g))
          g: [
            for (final i in found)
              if (interactionGroupOf(i) == g) i,
          ],
    };

/// "Drug A with Drug B", or just the drug (an allergy match).
String interactionDrugs(PocInteraction i) =>
    i.drugB.trim().isEmpty ? i.drugA : '${i.drugA} with ${i.drugB}';

/// The line under the drugs while an interaction is closed.
String interactionSummary(PocInteraction i) =>
    i.label.trim().isNotEmpty ? i.label.trim() : i.title.trim();

/// The full text of an interaction: what was sent, each under its title.
List<({String title, String text})> interactionDetails(PocInteraction i) => [
      for (final (title, text) in [
        // Its heading does not say how serious an allergy or duplicate is.
        if (const {InteractionGroup.allergy, InteractionGroup.duplicate, InteractionGroup.other}
            .contains(interactionGroupOf(i)))
          ('Severity', _capital(i.severity)),
        ('', i.detail),
        ('How and why they interact', i.mechanism),
        ('Risks', i.effects),
        ('How to manage', i.management),
        ('Evidence', i.evidence),
        ('Source', i.source),
      ])
        if (text.trim().isNotEmpty) (title: title, text: text.trim()),
    ];

String _capital(String s) {
  final t = s.trim();
  return t.isEmpty ? '' : t[0].toUpperCase() + t.substring(1);
}

/// The warning above the list ('' when everything was checked).
String interactionWarning(PocInteractionCheck c) => switch (c.status) {
      InteractionCheckStatus.complete => '',
      InteractionCheckStatus.incomplete => [
          'This check is not complete.',
          if (c.message.trim().isNotEmpty) c.message.trim(),
          if (c.notChecked.isNotEmpty) 'Not checked: ${c.notChecked.join(', ')}.',
        ].join(' '),
      InteractionCheckStatus.unavailable => [
          'The medications could not be checked for drug interactions.',
          if (c.message.trim().isNotEmpty) c.message.trim(),
        ].join(' '),
    };

/// Said instead of an empty list ('' when the warning already says it all).
String noInteractionsText(PocInteractionCheck c) => switch (c.status) {
      InteractionCheckStatus.complete => c.basic ? kNoInteractions : 'No interactions found.',
      InteractionCheckStatus.incomplete => 'Nothing was found in what could be checked.',
      InteractionCheckStatus.unavailable => '',
    };

/// The note under the list: what the check covers, its source and time.
String interactionNote(PocInteractionCheck c) {
  if (c.basic) return kInteractionScope;
  // A check that did not run has no source or time.
  final ran = c.status != InteractionCheckStatus.unavailable;
  final at = ran ? ClinicTime.parse(c.checkedAt) : null;
  return [
    if (ran && c.source.trim().isNotEmpty) 'Source: ${c.source.trim()}.',
    if (at != null) 'Checked ${usDate(at)} ${ClinicTime.time12(at)}.',
    kInteractionCaution,
  ].join(' ');
}

/// What Copy Interactions puts on the clipboard: everything, opened or not,
/// with the warning and the note so it is not read as more than it is.
String interactionsText(PocInteractionCheck c) => [
      interactionWarning(c),
      if (c.interactions.isEmpty) noInteractionsText(c),
      for (final MapEntry(key: g, value: list) in groupInteractions(c.interactions).entries)
        for (final i in list)
          [
            '${g.label}: ${interactionDrugs(i)}',
            interactionSummary(i),
            for (final d in interactionDetails(i))
              d.title.isEmpty ? d.text : '${d.title}: ${d.text}',
          ].where((l) => l.isNotEmpty).join('\n'),
      interactionNote(c),
    ].where((p) => p.isNotEmpty).join('\n\n');
