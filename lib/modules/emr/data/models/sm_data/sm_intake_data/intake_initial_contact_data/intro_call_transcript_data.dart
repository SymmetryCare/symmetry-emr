/// Where the intro call transcript stands. The backend sends the upper-case
/// name; anything it adds later reads as [notRecorded] unless messages came.
enum IntroCallTranscriptStatus {
  /// The transcript is in [IntroCallTranscriptData.messages].
  ready,

  /// The call has ended and is still being turned into text.
  processing,

  /// "Intro Call Complete" was ticked but no call was recorded.
  notRecorded,

  /// The call was recorded but could not be turned into text.
  failed,
}

/// One thing said in the call.
class IntroCallMessage {
  /// The agency's own staff (shown on the left, like RIS); otherwise the
  /// patient or their representative (right).
  final bool isStaff;
  final String speakerName;
  final String text;

  /// Local time, null when unknown.
  final DateTime? spokenAt;

  const IntroCallMessage({
    required this.isStaff,
    required this.speakerName,
    required this.text,
    this.spokenAt,
  });
}

/// The RIS intro call of a patient, as EMR shows it (read-only).
/// `GET /initial-contact/patient/:pt_id/intro-call-transcript`, see
/// docs/intro-call-transcript-backend-spec.md.
class IntroCallTranscriptData {
  final IntroCallTranscriptStatus status;

  /// When the call started, local time.
  final DateTime? startedAt;
  final int? durationSeconds;
  final String staffName;
  final List<IntroCallMessage> messages;

  const IntroCallTranscriptData({
    required this.status,
    this.startedAt,
    this.durationSeconds,
    this.staffName = '',
    this.messages = const [],
  });

  static const none = IntroCallTranscriptData(status: IntroCallTranscriptStatus.notRecorded);

  factory IntroCallTranscriptData.fromJson(Object? json) {
    if (json is! Map) return none;
    final rawMessages = json['messages'];
    final messages = <IntroCallMessage>[
      if (rawMessages is List)
        for (final m in rawMessages)
          if (m is Map && _text(m['text']).isNotEmpty)
            IntroCallMessage(
              isStaff: _text(m['speaker']).toUpperCase() == 'STAFF',
              speakerName: _text(m['speakerName']),
              text: _text(m['text']),
              spokenAt: _instant(m['spokenAt']),
            ),
    ];
    final status = switch (_text(json['status']).toUpperCase()) {
      'PROCESSING' => IntroCallTranscriptStatus.processing,
      'FAILED' => IntroCallTranscriptStatus.failed,
      _ => messages.isEmpty ? IntroCallTranscriptStatus.notRecorded : IntroCallTranscriptStatus.ready,
    };
    final duration = json['durationSeconds'];
    return IntroCallTranscriptData(
      status: status,
      startedAt: _instant(json['startedAt']),
      durationSeconds: duration is num ? duration.toInt() : null,
      staffName: _text(json['staffName']),
      messages: messages,
    );
  }

  static String _text(Object? v) => v?.toString().trim() ?? '';

  /// Call times are real UTC instants (the backend's `now()`), not the
  /// clinic wall-clock values visits use, so these are converted to local.
  static DateTime? _instant(Object? v) => DateTime.tryParse(_text(v))?.toLocal();
}
