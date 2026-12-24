import 'package:dio/dio.dart';

/// Turns a failed API call into a sentence a user can act on.
///
/// Dio throws on any non-2xx status, so without this every failure ends up in
/// a `catch` that says "Something went wrong!" and the server's own reason is
/// lost. Order of preference:
///   1. no connection / timeout  → say so;
///   2. the server's `message`   → use it, unless it reads like a stack trace
///      or a database error;
///   3. the HTTP status          → a plain sentence for that status.
///
/// [statusMessages] lets a caller word a status for its own action, e.g.
/// `{409: 'This patient is already in Intake.'}`.
String friendlyApiError(
  Object error, {
  Map<int, String> statusMessages = const {},
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionError:
        return "Can't reach the server. Check your internet connection and try again.";
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server took too long to respond. Please try again.';
      case DioExceptionType.cancel:
        return 'The request was cancelled.';
      default:
        break;
    }
    final response = error.response;
    if (response != null) {
      return friendlyStatusError(
        response.statusCode,
        response.data,
        statusMessages: statusMessages,
        fallback: fallback,
      );
    }
  }
  return fallback;
}

/// Same as [friendlyApiError], for a response that came back without throwing.
String friendlyStatusError(
  int? statusCode,
  Object? body, {
  Map<int, String> statusMessages = const {},
  String fallback = 'Something went wrong. Please try again.',
}) {
  final serverMessage = _serverMessage(body);
  if (serverMessage != null) return serverMessage;
  if (statusCode != null && statusMessages.containsKey(statusCode)) {
    return statusMessages[statusCode]!;
  }
  switch (statusCode) {
    case 400:
    case 422:
      return 'Some of the details are missing or not valid. Please check them and try again.';
    case 401:
      return 'Your session has expired. Please sign in again.';
    case 403:
      return "You don't have permission to do this. Ask your administrator for access.";
    case 404:
      return "This record couldn't be found. It may have been moved or removed. Refresh and try again.";
    case 409:
      return 'This already exists or has already been done. Refresh to see the latest.';
    case 429:
      return 'Too many requests. Please wait a moment and try again.';
  }
  if (statusCode != null && statusCode >= 500) {
    return 'The server ran into a problem (error $statusCode). Please try again in a few minutes.';
  }
  return fallback;
}

/// The `message` the backend sent, if it is fit to show a user. NestJS sends a
/// list of strings for validation errors; those are joined. A clinician
/// validation (Clinician Reference Guide §13: 409 `{ code, issues }`) is
/// written for the user: its blocking issues are shown as they are, one per
/// line, however long.
String? _serverMessage(Object? body) {
  if (body is! Map) return null;
  final issues = body['issues'];
  if (issues is List && body['code'] is String) {
    final blocking = issues
        .whereType<Map>()
        .where((i) => i['severity'] == 'BLOCK' && i['message'] is String)
        .map((i) => _sentence(i['message'] as String))
        .where((m) => m.isNotEmpty)
        .toList();
    if (blocking.isNotEmpty) return blocking.join('\n');
  }
  final raw = body['message'] ?? body['error'];
  String? text;
  if (raw is String) {
    text = raw;
  } else if (raw is List) {
    final parts = raw.whereType<String>().map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (parts.any(_looksTechnical)) return null;
    text = parts.map(_sentence).join(' ');
  }
  text = text?.trim();
  if (text == null || text.isEmpty || _looksTechnical(text)) return null;
  return _sentence(text);
}

final _technical = RegExp(
  r'exception|error:|stack|constraint|violates|sql|query|relation "|column "|'
  r'undefined|null value|cannot read|typeerror|econn|internal server error|'
  r'^bad request$|^not found$|^forbidden$|^unauthorized$|^conflict$',
  caseSensitive: false,
);

/// snake_case or camelCase field names (`fk_pt_id`, `ptId`) mean a
/// validation message written for developers.
final _fieldName = RegExp(r'\b[a-z]+_[a-z0-9_]+\b|\b[a-z]+[A-Z][a-zA-Z]*\b');

bool _looksTechnical(String text) =>
    text.length > 220 || _technical.hasMatch(text) || _fieldName.hasMatch(text);

/// True when [text] was written for developers (SQL, stack traces, field
/// names, bare HTTP reason phrases) rather than for the person using the app.
/// The shared popups use this to swap such text for a plain sentence.
bool looksTechnicalMessage(String text) =>
    _looksTechnical(text.trim()) || _reasonPhrase.hasMatch(text.trim());

final _reasonPhrase = RegExp(
  r'^(ok|created|accepted|no content|success|error|failed|null|'
  r'bad request|not found|forbidden|unauthorized|conflict|'
  r'internal server error|service unavailable|bad gateway|gateway timeout|'
  r'request failed with status code \d+|http status \d+)[.!]?$',
  caseSensitive: false,
);

/// Capitalised, ending in a full stop.
String _sentence(String s) {
  final t = s.trim();
  if (t.isEmpty) return t;
  final capped = t[0].toUpperCase() + t.substring(1);
  return RegExp(r'[.!?]$').hasMatch(capped) ? capped : '$capped.';
}
