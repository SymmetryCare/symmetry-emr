class ReviewPercentagesRepository {
  static const String all = '/review-queue/review-percentages';

  static String forClinician(int clinicianId) => '$all/$clinicianId';
}
