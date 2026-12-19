/// What the app shows when a value is missing.
///
/// Use these instead of "-", "--" or "—": a dash reads like a broken or
/// half-loaded screen, "N/A" says clearly that there is no value.
const String kEmptyValue = 'N/A';

/// Shown in place of a clinician / provider name that is not set.
const String kUnassigned = 'Unassigned';

/// Placeholders the backend (or older code) sends for "nothing here".
const Set<String> _blankMarkers = {'', '-', '--', '—', '–', 'null', 'NULL'};

/// True when [v] is null, empty, or only a placeholder like "-" or "null".
bool isBlankValue(String? v) => v == null || _blankMarkers.contains(v.trim());

/// [v] trimmed, or [fallback] ("N/A" by default) when it is missing.
String orEmpty(String? v, {String fallback = kEmptyValue}) =>
    isBlankValue(v) ? fallback : v!.trim();

/// A dropdown value read back for display: its "Select" placeholder (nothing
/// picked) is shown as N/A, like any other missing value.
String pickedOrEmpty(String? v) =>
    v != null && v.trim().toLowerCase() == 'select' ? kEmptyValue : orEmpty(v);
