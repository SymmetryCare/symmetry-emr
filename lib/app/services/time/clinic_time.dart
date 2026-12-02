/// One place for how EMR reads and writes visit times.
///
/// The backend stores a visit's time as the clinic's wall-clock time in UTC
/// fields: a 7:00 AM visit is `...T07:00:00Z` (see the backend's
/// `scheduling-request.rules.ts`, `wallClockNow` / `dayBounds`). The `Z` does
/// not mean the instant is 07:00 UTC, so it must never be converted with
/// `.toLocal()` - for a user in India that shows 12:30 PM, in California 11 PM
/// the day before. RIS keeps the UTC fields as they are (`CalendarVisit._wall`)
/// and so does this.
///
/// Reading ([parse]) returns a plain local `DateTime` whose year..minute are
/// the wall-clock fields, so everything downstream (DateFormat, day grouping,
/// `DateUtils.isSameDay`, comparisons with [now]) works without more
/// conversions. Writing ([toWire]) is the exact inverse.
class ClinicTime {
  ClinicTime._();

  /// "2026-11-25T18:00:00.000Z" -> 25 Nov 2026 18:00 (local DateTime holding
  /// those wall-clock fields). A value without an offset is read as it is.
  /// Null for null, empty or malformed input.
  static DateTime? parse(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return null;
    final u = parsed.isUtc ? parsed : (_hasOffset(text) ? parsed.toUtc() : parsed);
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  static bool _hasOffset(String s) => RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(s);

  /// Same as [parse] but never null: [fallback] (or the epoch) when unreadable.
  static DateTime parseOr(String? value, [DateTime? fallback]) => parse(value) ?? fallback ?? DateTime(1970);

  /// The clinic's "now" as a wall-clock `DateTime`. Like RIS, the clinic is
  /// taken to be where the browser is, so this is the device's local time;
  /// comparing it with [parse]d visit times is then like for like.
  static DateTime now() => DateTime.now();

  /// The clinic's today at midnight.
  static DateTime today() {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }

  /// "yyyy-MM-dd" of [day] (default: the clinic's today), the form the
  /// backend's `?date=` / `dateFrom` / `dateTo` parameters take.
  static String ymd([DateTime? day]) {
    final d = day ?? now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  /// A wall-clock `DateTime` (date and time as the user picked them) as the
  /// backend wants it: the same fields as UTC, "2026-11-25T18:00:00.000Z".
  /// Never use `toUtc()` for this - it shifts the hour by the device's offset.
  static String toWire(DateTime wall) =>
      DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second).toIso8601String();

  /// "h:mm a" of a wall-clock time, "--" when it is null.
  static String time12(DateTime? t) {
    if (t == null) return '--';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }
}
