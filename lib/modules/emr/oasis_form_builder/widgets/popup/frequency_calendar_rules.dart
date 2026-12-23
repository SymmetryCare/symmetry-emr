// Pure rules of a Physician Order's "Edit Frequencies" (no widgets, no API),
// so they can be tested on the VM.

/// Whether a checkbox option is the Physician Order's "Edit Frequencies":
/// ticking it opens the patient's calendar instead of a text box.
bool isEditFrequencies(String label) =>
    label.replaceAll(RegExp(r'<[^>]+>'), '').trim().toLowerCase() ==
    'edit frequencies';

/// What "Edit Frequencies" says on screen: "Add Frequency" until something is
/// added, i.e. the patient has no frequency yet and this order scheduled no
/// visit. [hasFrequency] null = not known, the saved label stays.
String frequencyOptionLabel(String label,
        {required bool? hasFrequency, String detail = ''}) =>
    hasFrequency == false && scheduledDateIn(detail) == null
        ? label.replaceAll(
            RegExp('edit frequencies', caseSensitive: false), 'Add Frequency')
        : label;

/// The date in an option's detail ("Visit scheduled for 12/22/2026", also
/// 12/22/26), shown on the calendar; null when there is none.
DateTime? scheduledDateIn(String text) {
  final m = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})\b').firstMatch(text);
  if (m == null) return null;
  final month = int.parse(m.group(1)!);
  final day = int.parse(m.group(2)!);
  var year = int.parse(m.group(3)!);
  if (year < 100) year += 2000;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  return date.month == month ? date : null;
}

/// The detail kept next to "Edit Frequencies" once the calendar was opened:
/// the one already there (the scheduled visit), else a note that it was.
String editFrequenciesDetail(String current) {
  final c = current.trim();
  return c.isEmpty || isEditFrequencies(c) ? 'Reviewed on the patient calendar' : c;
}
