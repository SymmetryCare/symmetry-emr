import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';

/// The timeline in date order, latest first like the other chart tabs (the
/// date each row shows, [FormEMRData.createdAt]). Rows with the same date keep
/// the API's order (newest first); rows whose date can't be read go last.
List<FormEMRData> visitTimelineLatestFirst(List<FormEMRData> rows) {
  final indexed = [
    for (var i = 0; i < rows.length; i++)
      (i: i, row: rows[i], at: DateTime.tryParse(rows[i].createdAt)),
  ];
  indexed.sort((a, b) {
    if (a.at == null || b.at == null) {
      if (a.at != null) return -1;
      if (b.at != null) return 1;
      return a.i.compareTo(b.i);
    }
    final byDate = b.at!.compareTo(a.at!);
    return byDate != 0 ? byDate : a.i.compareTo(b.i);
  });
  return [for (final e in indexed) e.row];
}
