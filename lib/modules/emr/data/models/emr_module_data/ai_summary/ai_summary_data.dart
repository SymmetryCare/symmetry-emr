/// One category of an AI summary: a heading and its points.
class AiSummarySection {
  final String heading;
  final List<String> points;

  const AiSummarySection({required this.heading, required this.points});

  factory AiSummarySection.fromJson(Map<String, dynamic> json) => AiSummarySection(
        heading: (json['heading'] ?? '').toString().trim(),
        points: (json['points'] is List ? json['points'] as List : const [])
            .map((p) => (p ?? '').toString().trim())
            .where((p) => p.isNotEmpty)
            .toList(),
      );
}

/// What the backend's /ai-summary endpoints return: the patient summary of a
/// New Visit Request, or the summary of a chart document or form.
class AiSummaryData {
  final String kind;
  final String title;
  final String? subtitle;
  final DateTime? generatedAt;
  final bool available;
  final String? overview;
  final List<AiSummarySection> sections;

  /// Why there is no summary, when [available] is false.
  final String? reason;

  const AiSummaryData({
    required this.kind,
    required this.title,
    this.subtitle,
    this.generatedAt,
    required this.available,
    this.overview,
    this.sections = const [],
    this.reason,
  });

  bool get isEmpty => (overview ?? '').isEmpty && sections.isEmpty;

  factory AiSummaryData.fromJson(Map<String, dynamic> json) {
    String? text(Object? v) {
      final s = (v ?? '').toString().trim();
      return s.isEmpty ? null : s;
    }

    return AiSummaryData(
      kind: (json['kind'] ?? '').toString(),
      title: text(json['title']) ?? 'AI Summary',
      subtitle: text(json['subtitle']),
      generatedAt: DateTime.tryParse((json['generatedAt'] ?? '').toString())?.toLocal(),
      available: json['available'] == true,
      overview: text(json['overview']),
      sections: (json['sections'] is List ? json['sections'] as List : const [])
          .whereType<Map>()
          .map((s) => AiSummarySection.fromJson(s.cast<String, dynamic>()))
          .where((s) => s.heading.isNotEmpty && s.points.isNotEmpty)
          .toList(),
      reason: text(json['reason']),
    );
  }
}
