import 'package:intl/intl.dart';

/// US display dates for the EMR (client review, 2026-12-04):
/// numeric dates are MM/dd/yyyy, dates with a month name read "Dec 5, 2026"
/// (never "5 Dec 2026"). Only for text on screen — API payloads keep
/// their own formats.
final DateFormat _usNumeric = DateFormat('MM/dd/yyyy');
final DateFormat _usText = DateFormat('MMM d, yyyy');

/// 12/05/2026
String usDate(DateTime d) => _usNumeric.format(d);

/// Dec 5, 2026
String usDateText(DateTime d) => _usText.format(d);

/// Turns a date string from the API (ISO, yyyy-MM-dd, yyyy/MM/dd,
/// MM-dd-yyyy, MM/dd/yyyy) into MM/dd/yyyy. Returns [empty] for a blank
/// value and the raw text when it cannot be read as a date.
String usDateFromString(String? raw, {String empty = '--'}) {
  final s = raw?.trim() ?? '';
  if (s.isEmpty) return empty;
  final d = parseAnyDate(s);
  return d == null ? s : usDate(d);
}

/// Reads the date formats the backend and older screens use.
DateTime? parseAnyDate(String s) {
  // Keep the calendar day as sent: converting "…T00:00:00Z" to local time
  // would show the day before in US time zones.
  final iso = DateTime.tryParse(s.replaceAll('/', '-'));
  if (iso != null && RegExp(r'^\d{4}').hasMatch(s)) {
    return DateTime(iso.year, iso.month, iso.day);
  }
  final m = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(s);
  if (m != null) {
    return DateTime(int.parse(m[3]!), int.parse(m[1]!), int.parse(m[2]!));
  }
  return null;
}
