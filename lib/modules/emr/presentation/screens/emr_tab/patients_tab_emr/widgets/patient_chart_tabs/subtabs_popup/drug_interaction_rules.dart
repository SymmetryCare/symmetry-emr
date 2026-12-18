// Pure rules of the Drug Interactions popup (no widgets, no API), so they can
// be tested on the VM. Backend: GET /patient-medications/interactions.
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';

/// Said under the list: what the check covers (there is no drug database).
const String kInteractionScope =
    'Checks the active medications for duplicate therapy (same ingredient or '
    'drug class) and the recorded allergies. It is not a drug-drug '
    'interaction check.';

const String kNoInteractions = 'No duplicate therapy or allergy matches found.';

/// "Duplicate Therapy:" / "Allergy:" — the card's heading.
String interactionHeading(PocInteraction i) =>
    '${i.title.isNotEmpty ? i.title : (i.type == 'allergy' ? 'Allergy' : 'Duplicate Therapy')}:';

/// "Drug A with Drug B", or just the drug (an allergy match).
String interactionDrugs(PocInteraction i) =>
    i.drugB.trim().isEmpty ? i.drugA : '${i.drugA} with ${i.drugB}';

/// What Copy Interactions puts on the clipboard.
String interactionsText(List<PocInteraction> found) => found.isEmpty
    ? kNoInteractions
    : found
        .map((i) => '${interactionHeading(i)}\n${interactionDrugs(i)}\n${i.label} - ${i.detail}')
        .join('\n\n');
