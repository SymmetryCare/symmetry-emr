/// Patient Chart > Patient Forms: the forms the logged-in clinician may
/// start for the patient, by discipline (GET /patient-form/new-forms), in the
/// three columns the screen shows. RN, PT, OT and ST get all of them; social
/// workers, dietitians, assistants and aides a shorter list.
class NewFormEntry {
  /// The Form master id to start (POST /patient-form/init).
  final int formId;
  final String label;

  const NewFormEntry({required this.formId, required this.label});

  static NewFormEntry? fromJson(dynamic j) {
    if (j is! Map) return null;
    final id = j['formId'];
    final formId = id is int ? id : int.tryParse('$id');
    final label = (j['label'] ?? '').toString().trim();
    if (formId == null || formId <= 0 || label.isEmpty) return null;
    return NewFormEntry(formId: formId, label: label);
  }
}

class NewFormsMenu {
  /// RN, PT, ... or null for office staff.
  final String? discipline;
  final List<List<NewFormEntry>> columns;

  const NewFormsMenu({required this.discipline, required this.columns});

  bool get isEmpty => columns.every((c) => c.isEmpty);

  factory NewFormsMenu.fromJson(dynamic j) {
    final cols = j is Map && j['columns'] is List ? j['columns'] as List : const [];
    return NewFormsMenu(
      discipline: j is Map && j['discipline'] != null ? '${j['discipline']}' : null,
      columns: [
        for (final c in cols)
          if (c is List) [for (final f in c) NewFormEntry.fromJson(f)].whereType<NewFormEntry>().toList(),
      ],
    );
  }
}
