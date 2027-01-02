/// The form groups with a review percentage, keyed as the backend keys them.
/// Only visit notes (client, 22 and 28 Dec 2026): the share of a clinician's
/// visit notes the Clinical Manager reviews. Which other forms go to QA is the
/// agency's Reviewed Forms setting (Establishment), not a percentage.
const reviewFormGroups = <String, String>{
  'visitNotes': 'Visit Notes',
};

/// Every clinician starts at 0%: no visit notes to review.
const defaultReviewPercentage = 0;

/// A typed percentage, or null unless it is a whole number from 0 to 100.
int? parseReviewPercentage(String text) {
  final value = int.tryParse(text.trim());
  return value == null || value < 0 || value > 100 ? null : value;
}

class ClinicianReviewPercentages {
  ClinicianReviewPercentages({
    required this.clinicianId,
    required this.name,
    required this.percentages,
  });

  factory ClinicianReviewPercentages.fromJson(Map<String, dynamic> json) {
    final values = json['percentages'] as Map? ?? const {};
    return ClinicianReviewPercentages(
      clinicianId: (json['clinicianId'] as num).toInt(),
      name: '${json['name'] ?? ''}',
      percentages: {
        for (final key in reviewFormGroups.keys)
          key: (values[key] as num?)?.toInt() ?? defaultReviewPercentage,
      },
    );
  }

  final int clinicianId;
  final String name;
  final Map<String, int> percentages;
}

class ReviewPercentagesData {
  const ReviewPercentagesData({required this.canEdit, required this.clinicians});

  factory ReviewPercentagesData.fromJson(Map<String, dynamic> json) =>
      ReviewPercentagesData(
        canEdit: json['canEdit'] == true,
        clinicians: [
          for (final c in json['clinicians'] as List? ?? const [])
            ClinicianReviewPercentages.fromJson(
                Map<String, dynamic>.from(c as Map)),
        ],
      );

  /// Whether the signed-in user may change them (the Clinical Manager).
  final bool canEdit;
  final List<ClinicianReviewPercentages> clinicians;
}
